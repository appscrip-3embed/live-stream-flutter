import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Stage size from the design mock-up.
  const stage = Size(374, 602);

  group('IsmLiveSpotlightLayout.compute', () {
    IsmLiveSpotlightLayoutResult layout(int k) =>
        IsmLiveSpotlightLayout.compute(stage: stage, stripCount: k);

    test('no strip: the spotlight fills the stage', () {
      final r = layout(0);
      expect(r.strip, isEmpty);
      expect(r.spotlight, const Rect.fromLTWH(0, 0, 374, 602));
    });

    test('1 co-host: one full-width strip tile', () {
      final r = layout(1);
      expect(r.spotlight, const Rect.fromLTWH(0, 243, 374, 359));
      expect(r.strip, [const Rect.fromLTWH(0, 0, 374, 239)]);
    });

    test('2 co-hosts: one row of two', () {
      final r = layout(2);
      expect(r.spotlight.height, 359);
      expect(r.strip.map((e) => e.size), everyElement(const Size(185, 239)));
      expect(r.strip[1].left, 189);
    });

    test('3 co-hosts: one row of three, 45% strip', () {
      final r = layout(3);
      expect(r.spotlight.height, 329);
      expect(r.spotlight.top, 273);
      expect(r.strip.map((e) => e.size), everyElement(const Size(122, 269)));
    });

    test('4 co-hosts: 2 + 2', () {
      final r = layout(4);
      expect(r.spotlight.height, 299);
      expect(r.strip.map((e) => e.size), everyElement(const Size(185, 147.5)));
      expect(r.strip[2].top, 151.5);
    });

    test('5 co-hosts: 3 + 2', () {
      final r = layout(5);
      expect(r.strip.take(3).map((e) => e.width), everyElement(122));
      expect(r.strip.skip(3).map((e) => e.width), everyElement(185));
    });

    test('6 slots: 3 + 3, and more are clamped to 6', () {
      expect(
        layout(6).strip.map((e) => e.size),
        everyElement(const Size(122, 147.5)),
      );
      expect(layout(9).strip, hasLength(6));
    });

    test('spotlight on top puts the strip below it', () {
      final r = IsmLiveSpotlightLayout.compute(
        stage: stage,
        stripCount: 2,
        position: IsmLiveSpotlightPosition.top,
      );
      expect(r.spotlight, const Rect.fromLTWH(0, 0, 374, 359));
      expect(r.strip.first.top, 363);
    });

    test('rows match the design table', () {
      expect(IsmLiveSpotlightLayout.stripRows(0), isEmpty);
      expect(IsmLiveSpotlightLayout.stripRows(3), [3]);
      expect(IsmLiveSpotlightLayout.stripRows(4), [2, 2]);
      expect(IsmLiveSpotlightLayout.stripRows(5), [3, 2]);
      expect(IsmLiveSpotlightLayout.stripRows(6), [3, 3]);
    });
  });

  group('IsmLiveSpotlightLayout.videoTileCount', () {
    test('up to 6 co-hosts all get video', () {
      for (var n = 0; n <= 6; n++) {
        expect(IsmLiveSpotlightLayout.videoTileCount(n), n);
      }
    });

    test('7+ co-hosts: 5 videos and the "+N" tile', () {
      expect(IsmLiveSpotlightLayout.videoTileCount(7), 5);
      expect(IsmLiveSpotlightLayout.videoTileCount(12), 5);
    });

    test('custom maximum and no overflow tile', () {
      expect(
        IsmLiveSpotlightLayout.videoTileCount(5, maxVideoTiles: 4),
        3,
      );
      expect(
        IsmLiveSpotlightLayout.videoTileCount(
          9,
          showOverflowTile: false,
        ),
        6,
      );
    });
  });

  group('IsmLiveSpotlightLayout.reconcileStage', () {
    test('fills in join order', () {
      expect(
        IsmLiveSpotlightLayout.reconcileStage<String>(
          order: ['a', 'b', 'c', 'd', 'e', 'f', 'g'],
          previous: const [],
          capacity: 5,
        ),
        ['a', 'b', 'c', 'd', 'e'],
      );
    });

    test('someone leaving is replaced by the next in join order, '
        'without moving the others', () {
      expect(
        IsmLiveSpotlightLayout.reconcileStage<String>(
          order: ['a', 'c', 'd', 'e', 'f', 'g'],
          previous: ['a', 'b', 'c', 'd', 'e'],
          capacity: 5,
        ),
        ['a', 'c', 'd', 'e', 'f'],
      );
    });

    test('never drops the kept (focused) co-host when trimming', () {
      expect(
        IsmLiveSpotlightLayout.reconcileStage<String>(
          order: ['a', 'b', 'c', 'g'],
          previous: ['a', 'b', 'c', 'g'],
          capacity: 3,
          keep: 'g',
        ),
        ['a', 'b', 'g'],
      );
    });
  });

  group('IsmLiveSpotlightLayout.ensureOnStage', () {
    test('takes the last slot', () {
      expect(
        IsmLiveSpotlightLayout.ensureOnStage<String>(['a', 'b', 'c'], 'x'),
        ['a', 'b', 'x'],
      );
    });

    test('skips the protected slot', () {
      expect(
        IsmLiveSpotlightLayout.ensureOnStage<String>(
          ['a', 'b', 'c'],
          'x',
          protect: 'c',
        ),
        ['a', 'x', 'c'],
      );
    });

    test('no change when already on stage', () {
      final stage = ['a', 'b'];
      expect(
        IsmLiveSpotlightLayout.ensureOnStage<String>(stage, 'b'),
        same(stage),
      );
    });
  });

  test('new config fields have design defaults and copy', () {
    const config = IsmLivePublisherGridConfig();
    expect(config.maxVideoTiles, 6);
    expect(config.stageBottomInset, isNull);
    expect(config.enableTapToFocus, isTrue);
    expect(config.showTalkingRing, isTrue);
    expect(config.showOverflowTile, isTrue);
    expect(config.enableHostControls, isTrue);
    final copy = config.copyWith(
      maxVideoTiles: 4,
      showOverflowTile: false,
      enableHostControls: false,
    );
    expect(copy.maxVideoTiles, 4);
    expect(copy.showOverflowTile, isFalse);
    expect(copy.enableHostControls, isFalse);
    expect(copy.tileSpacing, config.tileSpacing);
  });

  group('IsmLiveSpotlightLayout.stageRect', () {
    // iPhone with a Dynamic Island: 393 x 852, safe areas 59 top / 34 bottom.
    // The grid is drawn full-bleed from the top of the screen.
    const viewport = Size(393, 852);
    const bottomSafeArea = 34.0;
    const commentBox = 60.0;

    test('ends 8 pt above the comment box with the default padding', () {
      final rect = IsmLiveSpotlightLayout.stageRect(
        viewport: viewport,
        topPad: 110,
        padding: const IsmLivePublisherGridConfig().padding,
        bottomInset: commentBox + bottomSafeArea,
      );
      expect(rect.top, 118);
      expect(rect.bottom, 852 - bottomSafeArea - commentBox - 8);
      expect(rect.left, 8);
      expect(rect.right, 393 - 8);
    });

    test('never collapses below 1 pt', () {
      final rect = IsmLiveSpotlightLayout.stageRect(
        viewport: const Size(10, 100),
        topPad: 90,
        padding: const EdgeInsets.all(8),
        bottomInset: 60,
      );
      expect(rect.width, 1);
      expect(rect.height, 1);
    });
  });
}
