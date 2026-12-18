import 'dart:async';

import 'package:appscrip_live_stream_component/src/views/stream_recording/recording_video_cache_manager.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

/// Fails every load through the event stream, like AVPlayer does on HTTP 403.
class _ForbiddenVideoPlayerPlatform extends VideoPlayerPlatform {
  int _nextPlayerId = 0;

  @override
  Future<void> init() async {}

  @override
  Future<int?> create(DataSource dataSource) async => _nextPlayerId++;

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async =>
      _nextPlayerId++;

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => Stream.error(
        PlatformException(code: 'VideoError', message: 'HTTP 403'),
      );

  @override
  Future<void> dispose(int playerId) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final cache = RecordingVideoCacheManager.instance;

  setUp(() => VideoPlayerPlatform.instance = _ForbiddenVideoPlayerPlatform());
  tearDown(cache.clearAll);

  /// Runs [body] and returns the errors that escaped without a handler.
  Future<List<Object>> unhandledErrorsOf(Future<void> Function() body) async {
    final unhandled = <Object>[];
    final done = Completer<void>();
    unawaited(runZonedGuarded(
      () async {
        await body();
        // Unhandled async errors are reported in a later microtask.
        await Future<void>.delayed(const Duration(milliseconds: 20));
        done.complete();
      },
      (error, _) => unhandled.add(error),
    ));
    await done.future.timeout(const Duration(seconds: 5));
    return unhandled;
  }

  test('a failed load reaches the caller and nothing escapes unhandled',
      () async {
    Object? caught;
    final unhandled = await unhandledErrorsOf(() async {
      try {
        await cache.getOrCreate('https://example.com/a.mp4',
            highPriority: true);
      } catch (e) {
        caught = e;
      }
    });

    expect(caught, isNotNull);
    expect(unhandled, isEmpty);
  });

  test('concurrent callers for the same URL all receive the failure',
      () async {
    var failures = 0;
    Future<void> load() async {
      try {
        await cache.getOrCreate('https://example.com/b.mp4',
            highPriority: true);
      } catch (_) {
        failures++;
      }
    }

    final unhandled =
        await unhandledErrorsOf(() => Future.wait([load(), load()]));

    expect(failures, 2);
    expect(unhandled, isEmpty);
  });
}
