import 'dart:async';

import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' show Client;
import 'package:livekit_client/livekit_client.dart' as lk;

/// Skips the SDK start-up (config, API calls) that this layout test never uses.
class _StreamController extends IsmLiveStreamController {
  _StreamController()
      : super(
          IsmLiveStreamViewModel(
            IsmLiveStreamRepository(IsmLiveApiWrapper(Client())),
          ),
        );

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  // ignore: must_call_super
  void onReady() {}
}

void main() {
  testWidgets('a stream page that was never joined can still be closed',
      (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    IsmLiveUtility.navigatorKey = navigatorKey;
    Get.put<IsmLiveStreamController>(_StreamController());
    Get.put(IsmLiveApiWrapper(Client()));
    IsmLivePkBinding().dependencies();
    addTearDown(Get.reset);

    // Room starts a periodic timer, so create it outside the fake clock.
    final room = (await tester.runAsync(() async => lk.Room()))!;
    addTearDown(room.dispose);
    await tester.pumpWidget(
      ScreenUtilInit(
        child: MaterialApp(
          navigatorKey: navigatorKey,
          home: const Text('home'),
        ),
      ),
    );
    unawaited(navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => IsmLiveStreamView(
          listener: room.createListener(),
          room: room,
          streamId: '6b2acaaf497d000001ebab5a',
          isHost: false,
          isNewStream: false,
          isScrolling: false,
          isSchedule: true,
          isInteractive: false,
        ),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(IsmLiveEndStreamButton), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(IsmLiveStreamView), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });
}
