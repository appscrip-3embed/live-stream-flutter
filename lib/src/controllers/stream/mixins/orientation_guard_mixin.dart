part of '../stream_controller.dart';

/// Keeps every published camera frame portrait.
///
/// On iOS, WebRTC rotates published frames from the *physical* device
/// orientation, even when the app UI is locked to portrait. A host who turns
/// the phone sideways therefore publishes landscape video, and the server-side
/// recording is saved in landscape. While a publisher holds the phone in
/// landscape this guard:
///  - shows the "rotate to portrait" prompt ([isLandscapeBlocked]),
///  - pauses (mutes) the local camera; audio keeps flowing,
///  - resumes the camera once the phone is upright again, unless the user
///    turned video off in the meantime.
///
/// The camera is muted with `stopOnMute: false` so capture keeps running and
/// resuming is instant (no camera restart).
mixin StreamOrientationGuardMixin {
  IsmLiveStreamController get _controller => Get.find();

  /// `true` while a publisher's phone is in landscape and video is held back.
  final RxBool isLandscapeBlocked = false.obs;

  /// `true` when the camera should be on but is paused only because of
  /// landscape. [IsmLiveStreamController.videoOn] keeps the user's intent.
  bool _videoPausedForOrientation = false;
  bool get isVideoPausedForOrientation => _videoPausedForOrientation;

  /// The exact track this guard muted, so resume can just re-enable it.
  lk.LocalVideoTrack? _guardMutedTrack;

  StreamSubscription<IsmLiveDeviceOrientation>? _orientationSubscription;
  Timer? _portraitResumeTimer;
  DateTime? _landscapeSince;

  static const Duration _portraitSettleDelay = Duration(milliseconds: 300);

  lk.LocalVideoTrack? get _localCameraTrack {
    final track = _controller.room?.localParticipant
        ?.getTrackPublicationBySource(lk.TrackSource.camera)
        ?.track;
    return track is lk.LocalVideoTrack ? track : null;
  }

  /// Whether the "rotate to portrait" prompt should show: the phone is
  /// sideways and this user publishes a camera (host, co-publisher, PK guest).
  bool get showPortraitPrompt =>
      isLandscapeBlocked.value &&
      (_controller.isPublishing ||
          (_controller.userRole?.isPkGuest ?? false));

  /// Starts watching orientation for the local publisher. Idempotent: call it
  /// from every path that publishes the camera.
  void startOrientationGuard() {
    if (_controller.isRtmp) return;
    IsmLivePortraitLock.acquire(IsmLivePortraitLock.publisherOwner);
    if (_orientationSubscription == null) {
      _orientationSubscription = IsmLiveDeviceOrientationService.stream
          .listen(_onDeviceOrientation);
      // Another listener (e.g. the Go Live preview) may already know the
      // phone is sideways; a broadcast stream would not replay that.
      final current = IsmLiveDeviceOrientationService.current;
      if (current.isLandscape) _onDeviceOrientation(current);
    }
  }

  /// Stops the guard and releases the portrait lock (stream ended / left).
  void stopOrientationGuard() {
    _portraitResumeTimer?.cancel();
    _portraitResumeTimer = null;
    unawaited(_orientationSubscription?.cancel());
    _orientationSubscription = null;
    IsmLivePortraitLock.release(IsmLivePortraitLock.publisherOwner);
    _trackLandscapeEnded();
    isLandscapeBlocked.value = false;
    _videoPausedForOrientation = false;
    _guardMutedTrack = null;
  }

  void _onDeviceOrientation(IsmLiveDeviceOrientation orientation) {
    if (orientation.isLandscape) {
      _portraitResumeTimer?.cancel();
      _portraitResumeTimer = null;
      if (!isLandscapeBlocked.value) {
        isLandscapeBlocked.value = true;
        _landscapeSince = DateTime.now();
        IsmLiveLog.info('Publisher rotated to landscape: pausing camera');
      }
      unawaited(enforcePortraitGuard());
    } else if (orientation.isPortrait && isLandscapeBlocked.value) {
      // Small settle delay so a phone wobbling around 45 degrees doesn't
      // flicker the camera on and off.
      _portraitResumeTimer?.cancel();
      _portraitResumeTimer = Timer(_portraitSettleDelay, () {
        _portraitResumeTimer = null;
        unawaited(_resumeAfterPortrait());
      });
    }
  }

  /// Mutes the live camera track while landscape. Safe to call after any
  /// (re)publish: does nothing in portrait or when video is already off.
  ///
  /// Not gated on the user role: the guard only starts from camera-publishing
  /// paths, and the role may not be resolved yet when the camera goes live.
  Future<void> enforcePortraitGuard() async {
    if (!isLandscapeBlocked.value) return;
    final track = _localCameraTrack;
    if (track == null || track.muted) {
      // No camera or the user already turned it off.
      return;
    }
    _videoPausedForOrientation = true;
    _guardMutedTrack = track;
    try {
      await track.mute(stopOnMute: false);
    } catch (e) {
      IsmLiveLog.error('enforcePortraitGuard mute error: $e');
    }
    _controller.update();
  }

  /// Marks the camera as "on, but paused for landscape" without touching
  /// the track. Used when a publish path runs while the phone is sideways.
  void _deferCameraUntilPortrait() {
    _controller.videoOn = true;
    _videoPausedForOrientation = true;
    _controller.update();
  }

  Future<void> _resumeAfterPortrait() async {
    if (!isLandscapeBlocked.value) return;
    isLandscapeBlocked.value = false;
    _trackLandscapeEnded();
    final shouldResume = _videoPausedForOrientation && _controller.videoOn;
    final guardTrack = _guardMutedTrack;
    _videoPausedForOrientation = false;
    _guardMutedTrack = null;
    if (!shouldResume) {
      _controller.update();
      return;
    }
    IsmLiveLog.info('Publisher back in portrait: resuming camera');
    try {
      final track = _localCameraTrack;
      if (track != null && identical(track, guardTrack) && track.muted) {
        // Capture kept running: just re-enable sending.
        await track.unmute(stopOnMute: false);
      } else {
        await _controller.room?.localParticipant?.setCameraEnabled(true);
      }
    } catch (e) {
      IsmLiveLog.error('Resume camera after portrait error: $e');
    }
    _controller.update();
  }

  /// Handles the user's own video toggle while the phone is in landscape.
  /// Returns `true` when handled here (the caller must not touch the camera).
  Future<bool> _handleVideoToggleWhileLandscape(bool turnOn) async {
    if (!isLandscapeBlocked.value) return false;
    if (turnOn) {
      // Remember the intent; the camera comes back once upright.
      _deferCameraUntilPortrait();
      return true;
    }
    _controller.videoOn = false;
    _videoPausedForOrientation = false;
    if (_guardMutedTrack != null) {
      // The guard muted without stopping capture. Unpublish so the camera
      // really turns off; turning video on later publishes a fresh track.
      _guardMutedTrack = null;
      await _controller.unpublishLocalCameraTrackOnly();
      _controller.update();
      return true;
    }
    return false;
  }

  void _trackLandscapeEnded() {
    final since = _landscapeSince;
    if (since == null) return;
    _landscapeSince = null;
    IsmLiveDelegate.trackEvent(
      IsmLiveAnalyticsEvent.publisherLandscapeBlocked,
      properties: [
        {
          'stream_id': _controller.streamId ?? '',
          'duration_ms': DateTime.now().difference(since).inMilliseconds,
        }
      ],
    );
  }
}
