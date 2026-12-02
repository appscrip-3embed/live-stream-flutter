import 'dart:async';

import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _jwt = 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0In0.abcDEF123_-xyz';

class _RecordingAnalytics extends IsmLiveAnalyticsDelegate {
  final events = <IsmLiveAnalyticsEventModel>[];

  @override
  void trackEventModel(IsmLiveAnalyticsEventModel event) => events.add(event);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('IsmLiveSdkError.sanitize', () {
    test('redacts JWTs', () {
      final out = IsmLiveSdkError.sanitize('token was $_jwt here');
      expect(out, isNot(contains(_jwt)));
      expect(out, contains('[redacted]'));
    });

    test('redacts access_token in a LiveKit wss URL', () {
      final out = IsmLiveSdkError.sanitize(
        'WebSocketException: wss://lk.example.com/rtc?access_token=abc.def&auto_subscribe=1',
      );
      expect(out, isNot(contains('abc.def')));
      expect(out, contains('access_token=[redacted]'));
      expect(out, contains('auto_subscribe=1'));
    });

    test('redacts password query values', () {
      expect(
        IsmLiveSdkError.sanitize('mqtt://h?password=hunter2'),
        isNot(contains('hunter2')),
      );
    });

    test('truncates to 160 characters', () {
      expect(IsmLiveSdkError.sanitize('x' * 500).length,
          IsmLiveSdkError.maxMessageLength);
    });

    test('endpointPath strips host and query', () {
      expect(
        IsmLiveSdkError.endpointPath('https://api.x.com/v1/stream?id=1'),
        '/v1/stream',
      );
      expect(IsmLiveSdkError.endpointPath('/v1/stream?token=1'), '/v1/stream');
    });
  });

  group('IsmLiveApiWrapper.headersForAnalytics', () {
    test('drops every secret header regardless of case', () {
      final out = IsmLiveApiWrapper.headersForAnalytics({
        'userToken': 'a',
        'LICENSEKEY': 'b',
        'appSecret': 'c',
        'usersecret': 'd',
        'Authorization': 'e',
        'rtcToken': 'f',
        'Content-Type': 'application/json',
      });
      expect(out, {'Content-Type': 'application/json'});
    });
  });

  group('IsmLiveDelegate.reportError', () {
    tearDown(() => IsmLiveDelegate.onError = null);

    test('is a no-op without a callback', () {
      IsmLiveDelegate.onError = null;
      expect(
        () => IsmLiveDelegate.reportError(
          source: IsmLiveErrorSource.internal,
          operation: 'op',
          errorType: IsmLiveErrorType.exception,
        ),
        returnsNormally,
      );
    });

    test('never throws when the callback throws', () {
      IsmLiveDelegate.onError = (_) => throw StateError('boom');
      expect(
        () => IsmLiveDelegate.reportError(
          source: IsmLiveErrorSource.internal,
          operation: 'op',
          errorType: IsmLiveErrorType.exception,
        ),
        returnsNormally,
      );
    });

    test('replaces exceptions whose text contains a token', () {
      IsmLiveSdkError? got;
      IsmLiveDelegate.onError = (e) => got = e;
      IsmLiveDelegate.reportError(
        source: IsmLiveErrorSource.livekit,
        operation: 'livekit_room_connect',
        errorType: IsmLiveErrorType.exception,
        endpoint: '/rtc?access_token=$_jwt',
        exception: Exception('failed wss://h/rtc?access_token=$_jwt'),
      );
      expect(got, isNotNull);
      expect(got!.exception, isA<IsmLiveRedactedException>());
      expect(got!.exception.toString(), isNot(contains(_jwt)));
      expect(got!.message, isNot(contains(_jwt)));
      expect(got!.endpoint, '/rtc');
    });

    test('keeps the original exception when it has no secret', () {
      IsmLiveSdkError? got;
      IsmLiveDelegate.onError = (e) => got = e;
      final ex = StateError('plain');
      IsmLiveDelegate.reportError(
        source: IsmLiveErrorSource.internal,
        operation: 'op',
        errorType: IsmLiveErrorType.exception,
        exception: ex,
      );
      expect(identical(got!.exception, ex), isTrue);
    });
  });

  group('IsmLiveApiWrapper.makeRequest', () {
    late List<IsmLiveSdkError> errors;
    late _RecordingAnalytics analytics;

    setUp(() {
      errors = [];
      analytics = _RecordingAnalytics();
      IsmLiveDelegate.onError = errors.add;
      IsmLiveDelegate.analyticsDelegate = analytics;
      IsmLiveDelegate.enabledAnalyticsEventTypes = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity'),
        (call) async => <String>['wifi'],
      );
    });

    tearDown(() {
      IsmLiveDelegate.onError = null;
      IsmLiveDelegate.analyticsDelegate = null;
    });

    Future<IsmLiveResponseModel> call(http.Client client) =>
        IsmLiveApiWrapper(client).makeRequest(
          '/v1/thing?x=1',
          baseUrl: 'https://example.test',
          type: IsmLiveRequestType.get,
          headers: const {'userToken': 'secret-token', 'Accept': '*/*'},
          showDialog: false,
        );

    test('500 reports http_5xx', () async {
      final res =
          await call(MockClient((_) async => http.Response('{}', 500)));
      expect(res.hasError, isTrue);
      expect(errors.single.errorType, IsmLiveErrorType.http5xx);
      expect(errors.single.statusCode, 500);
      expect(errors.single.endpoint, '/v1/thing');
      expect(errors.single.method, 'GET');
    });

    test('404 reports http_4xx with the API message', () async {
      await call(MockClient(
        (_) async => http.Response('{"message":"Stream not found"}', 404),
      ));
      expect(errors.single.errorType, IsmLiveErrorType.http4xx);
      expect(errors.single.message, 'Stream not found');
    });

    test('200 reports nothing and strips secret headers from apiResult',
        () async {
      await call(MockClient((_) async => http.Response('{}', 200)));
      expect(errors, isEmpty);
      final props = analytics.events.single.properties!.first;
      expect(props['headers'], {'Accept': '*/*'});
      expect(props['has_error'], isFalse);
    });

    test('timeout reports timeout and emits apiResult has_error', () async {
      await call(MockClient((_) async => throw TimeoutException('slow')));
      expect(errors.single.errorType, IsmLiveErrorType.timeout);
      expect(errors.single.source, IsmLiveErrorSource.api);
      final props = analytics.events.single.properties!.first;
      expect(props['has_error'], isTrue);
      expect(props['error_type'], 'timeout');
      expect(props['headers'], {'Accept': '*/*'});
    });

    test('generic exception reports exception', () async {
      await call(MockClient((_) async => throw StateError('bad')));
      expect(errors.single.errorType, IsmLiveErrorType.exception);
      expect(errors.single.exception, isA<StateError>());
    });

    test('no internet reports no_internet', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity'),
        (call) async => <String>['none'],
      );
      await call(MockClient((_) async => http.Response('{}', 200)));
      expect(errors.single.errorType, IsmLiveErrorType.noInternet);
      expect(
          analytics.events.single.properties!.first['error_type'], 'no_internet');
    });
  });
}
