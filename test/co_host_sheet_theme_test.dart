import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<IsmLiveCoHostSheetStyle> resolve(
    WidgetTester tester, {
    IsmLiveCoHostSheetTheme? theme,
    Brightness brightness = Brightness.light,
  }) async {
    late IsmLiveCoHostSheetStyle style;
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, __) => MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Builder(
            builder: (context) {
              style = IsmLiveCoHostSheetStyle.of(context, theme: theme);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    return style;
  }

  testWidgets('design defaults in light mode', (tester) async {
    final s = await resolve(tester, theme: const IsmLiveCoHostSheetTheme());
    expect(s.backgroundColor, Colors.white);
    expect(s.titleColor, const Color(0xFF001E57));
    expect(s.accentColor, const Color(0xFF006CD8));
    expect(s.dangerColor, const Color(0xFFC62828));
    expect(s.showHandle, isTrue);
    expect(s.buttonHeight, 48);
    expect(s.layoutOptionSelectedColor, s.accentColor);
    expect(s.iconColor, s.titleColor);
    expect(s.titleStyle.color, s.titleColor);
  });

  testWidgets('dark mode defaults', (tester) async {
    final s = await resolve(
      tester,
      theme: const IsmLiveCoHostSheetTheme(),
      brightness: Brightness.dark,
    );
    expect(s.backgroundColor, const Color(0xFF121212));
    expect(s.titleColor, Colors.white);
  });

  testWidgets('app values win, and text styles merge over the defaults',
      (tester) async {
    final s = await resolve(
      tester,
      theme: const IsmLiveCoHostSheetTheme(
        backgroundColor: Colors.black,
        titleColor: Colors.amber,
        accentColor: Colors.green,
        fontFamily: 'Inter',
        titleStyle: TextStyle(fontSize: 22),
        layoutOptionSelectedColor: Colors.pink,
        layoutButtonIcon: Icons.grid_view,
        showHandle: false,
      ),
    );
    expect(s.backgroundColor, Colors.black);
    expect(s.accentColor, Colors.green);
    expect(s.hostBadgeColor, Colors.green);
    expect(s.layoutOptionSelectedColor, Colors.pink);
    expect(s.layoutButtonIcon, Icons.grid_view);
    expect(s.showHandle, isFalse);
    // Only the size was overridden: colour, weight and font are kept.
    expect(s.titleStyle.fontSize, 22);
    expect(s.titleStyle.color, Colors.amber);
    expect(s.titleStyle.fontWeight, FontWeight.w600);
    expect(s.titleStyle.fontFamily, 'Inter');
    expect(s.subtitleStyle.fontFamily, 'Inter');
  });

  test('config carries the sheet theme and copies it', () {
    const config = IsmLivePublisherGridConfig();
    expect(config.layoutButtonBuilder, isNull);
    final copy = config.copyWith(
      sheetTheme: const IsmLiveCoHostSheetTheme(dangerColor: Colors.orange),
    );
    expect(copy.sheetTheme.dangerColor, Colors.orange);
    expect(
      copy.sheetTheme.copyWith(accentColor: Colors.red).dangerColor,
      Colors.orange,
    );
  });
}
