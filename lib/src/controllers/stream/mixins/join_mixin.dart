part of '../stream_controller.dart';

// Shared join-stream utilities: video presets, orchestration entry points.
mixin StreamJoinMixin {
  // Get references to the necessary controllers and wrappers using Get.find()
  IsmLiveStreamController get _controller => Get.find();
  IsmLiveDBWrapper get _dbWrapper => Get.find();

  // Check if Go Live is enabled by checking if the description controller is not empty
  bool get isGoLiveEnabled => _controller.descriptionController.isNotEmpty;

  // ---------------------------------------------------------------------------
  // Shared video quality presets
  //
  // NOTE:
  // - Use ONE source of truth for dimensions/bitrates across:
  //   - camera capture (manual track creation)
  //   - room default capture options
  //   - publish options / simulcast layers
  // ---------------------------------------------------------------------------

  // HD: 1080p, 30fps ~6Mbps (industry-standard live baseline).
  // Dimensions are the camera sensor's native landscape size (1920x1080);
  // WebRTC rotates frames to the device orientation, so the published video
  // is portrait only while the phone is upright. Portrait is enforced by
  // [StreamOrientationGuardMixin], not by these presets.
  static const lk.VideoParameters _lkHdVideoParams = lk.VideoParameters(
    dimensions: // lk.VideoDimensions(1080, 1920),
        lk.VideoDimensionsPresets.h1080_169,
    encoding: lk.VideoEncoding(
      maxFramerate: 30,
      maxBitrate: 6000 * 1000,
    ),
  );

  // SD: 30fps ~3Mbps
  static const lk.VideoParameters _lkSdVideoParams = lk.VideoParameters(
    dimensions: // lk.VideoDimensions(720, 1280),
        lk.VideoDimensionsPresets.h720_169,
    encoding: lk.VideoEncoding(
      maxFramerate: 25,
      maxBitrate: 2500 * 1000,
    ),
  );

  /// Restream: quality between SD and full HD, tuned for external platforms.
  static const lk.VideoParameters _lkRestreamVideoParams = lk.VideoParameters(
    dimensions: // lk.VideoDimensions(720, 1280),
        lk.VideoDimensionsPresets.h720_169,
    encoding: lk.VideoEncoding(
      maxFramerate: 30,
      maxBitrate: 4000 * 1000,
    ),
  );

  lk.VideoParameters _resolveLkVideoParams({
    required bool hdBroadcast,
    required bool restream,
  }) {
    if (hdBroadcast) return _lkHdVideoParams;
    if (restream) return _lkRestreamVideoParams;
    return _lkSdVideoParams;
  }

  // Note: Simulcast layers are currently not used; keep the resolver ready
  // for future multi-bitrate setups if needed.

  /// True for a scheduled stream that has no real stream id yet (null, blank or
  /// the 24-zero placeholder). Real ids can contain runs of zeros.
  bool isScheduleStreamNotStartedYet(IsmLiveStreamDataModel stream) =>
      stream.isScheduledStream == true &&
      !IsmLiveStreamId.isValid(stream.streamId);

// Initialize the page controller
  void initialize(int index) {
    _controller.pageController = PageController(
      initialPage: index,
    );
  }
}