import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('IsmLiveDeviceOrientation.fromWire', () {
    test('parses native values', () {
      expect(IsmLiveDeviceOrientation.fromWire('landscapeLeft'),
          IsmLiveDeviceOrientation.landscapeLeft);
      expect(IsmLiveDeviceOrientation.fromWire('portraitUp'),
          IsmLiveDeviceOrientation.portraitUp);
      expect(IsmLiveDeviceOrientation.fromWire('faceUp'),
          IsmLiveDeviceOrientation.unknown);
      expect(IsmLiveDeviceOrientation.fromWire(null),
          IsmLiveDeviceOrientation.unknown);
    });

    test('classifies landscape and portrait', () {
      expect(IsmLiveDeviceOrientation.landscapeRight.isLandscape, isTrue);
      expect(IsmLiveDeviceOrientation.portraitDown.isPortrait, isTrue);
      expect(IsmLiveDeviceOrientation.unknown.isLandscape, isFalse);
      expect(IsmLiveDeviceOrientation.unknown.isPortrait, isFalse);
    });
  });

  group('IsmLivePortraitLock', () {
    final calls = <List<String>>[];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          calls.add(List<String>.from(call.arguments as List));
        }
        return null;
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    test('Go Live -> stream handoff never unlocks', () {
      IsmLivePortraitLock.acquire(IsmLivePortraitLock.goLiveOwner);
      // Stream view takes the lock before the Go Live view is disposed.
      IsmLivePortraitLock.acquire(IsmLivePortraitLock.publisherOwner);
      IsmLivePortraitLock.release(IsmLivePortraitLock.goLiveOwner);
      expect(IsmLivePortraitLock.isLocked, isTrue);
      expect(calls, [
        ['DeviceOrientation.portraitUp'],
      ]);

      IsmLivePortraitLock.release(IsmLivePortraitLock.publisherOwner);
      expect(IsmLivePortraitLock.isLocked, isFalse);
      // Default restore: defer to the app's Info.plist / manifest.
      expect(calls.last, isEmpty);
      expect(calls, hasLength(2));
    });

    test('releasing an owner that never acquired is a no-op', () {
      IsmLivePortraitLock.release(IsmLivePortraitLock.publisherOwner);
      expect(calls, isEmpty);
    });
  });

  group('IsmLiveDeviceOrientationService', () {
    const channel =
        EventChannel('appscrip_live_stream_component/device_orientation');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(channel, null);
    });

    test('maps native events and drops unknown values', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
        channel,
        MockStreamHandler.inline(
          onListen: (_, sink) {
            sink
              ..success('portraitUp')
              ..success('faceUp')
              ..success('landscapeLeft')
              ..endOfStream();
          },
        ),
      );

      final events = <IsmLiveDeviceOrientation>[];
      final subscription =
          IsmLiveDeviceOrientationService.stream.listen(events.add);
      await pumpEventQueue();

      expect(events, [
        IsmLiveDeviceOrientation.portraitUp,
        IsmLiveDeviceOrientation.landscapeLeft,
      ]);
      expect(IsmLiveDeviceOrientationService.current,
          IsmLiveDeviceOrientation.landscapeLeft);

      await subscription.cancel();
      // Native listener stops with the last subscriber; cache resets.
      expect(IsmLiveDeviceOrientationService.current,
          IsmLiveDeviceOrientation.unknown);
    });
  });
}
