import 'dart:async';

import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Physical orientation of the device, independent of the app's locked
/// interface orientation.
enum IsmLiveDeviceOrientation {
  portraitUp,
  portraitDown,
  landscapeLeft,
  landscapeRight,
  unknown;

  bool get isLandscape =>
      this == IsmLiveDeviceOrientation.landscapeLeft ||
      this == IsmLiveDeviceOrientation.landscapeRight;

  bool get isPortrait =>
      this == IsmLiveDeviceOrientation.portraitUp ||
      this == IsmLiveDeviceOrientation.portraitDown;

  static IsmLiveDeviceOrientation fromWire(Object? value) =>
      IsmLiveDeviceOrientation.values.firstWhere(
        (e) => e.name == value,
        orElse: () => IsmLiveDeviceOrientation.unknown,
      );
}

/// Streams the physical device orientation from the native plugin.
///
/// Needed because a portrait-locked UI never reports landscape through
/// `MediaQuery`, yet on iOS WebRTC still rotates published camera frames when
/// the phone is turned sideways.
class IsmLiveDeviceOrientationService {
  IsmLiveDeviceOrientationService._();

  static const EventChannel _channel =
      EventChannel('appscrip_live_stream_component/device_orientation');

  static IsmLiveDeviceOrientation _current = IsmLiveDeviceOrientation.unknown;

  /// Last orientation reported while someone was listening.
  static IsmLiveDeviceOrientation get current => _current;

  static StreamSubscription<dynamic>? _nativeSubscription;

  static final StreamController<IsmLiveDeviceOrientation> _controller =
      StreamController<IsmLiveDeviceOrientation>.broadcast(
    onListen: _startNative,
    onCancel: _stopNative,
  );

  static bool get _isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  /// Shared stream; the native sensor runs only while it has listeners.
  static Stream<IsmLiveDeviceOrientation> get stream =>
      _isSupported ? _controller.stream : const Stream.empty();

  static void _startNative() {
    _nativeSubscription ??= _channel.receiveBroadcastStream().listen(
      (event) {
        final orientation = IsmLiveDeviceOrientation.fromWire(event);
        if (orientation == IsmLiveDeviceOrientation.unknown) return;
        _current = orientation;
        _controller.add(orientation);
      },
      onError: (Object error) =>
          IsmLiveLog.error('Device orientation stream error: $error'),
    );
  }

  static void _stopNative() {
    unawaited(_nativeSubscription?.cancel());
    _nativeSubscription = null;
    _current = IsmLiveDeviceOrientation.unknown;
  }
}

/// Locks the app UI to portrait while any SDK publisher screen needs it.
///
/// Reference-counted by owner, so the Go Live preview handing over to the
/// stream view never briefly unlocks. When the last owner releases, the
/// orientations from
/// [IsmLiveStreamScreenConfigure.orientationsAfterStream] are applied
/// (default: the app's Info.plist / manifest settings).
class IsmLivePortraitLock {
  IsmLivePortraitLock._();

  static const String goLiveOwner = 'go_live_preview';
  static const String publisherOwner = 'stream_publisher';

  static final Set<String> _owners = <String>{};

  static bool get isLocked => _owners.isNotEmpty;

  static void acquire(String owner) {
    if (kIsWeb) return;
    final wasLocked = _owners.isNotEmpty;
    _owners.add(owner);
    if (!wasLocked) {
      unawaited(
        SystemChrome.setPreferredOrientations(
          const [DeviceOrientation.portraitUp],
        ),
      );
    }
  }

  static void release(String owner) {
    if (kIsWeb) return;
    if (!_owners.remove(owner) || _owners.isNotEmpty) return;
    unawaited(
      SystemChrome.setPreferredOrientations(
        IsmLiveDelegate.streamScreenConfigure.orientationsAfterStream ??
            const <DeviceOrientation>[],
      ),
    );
  }
}
