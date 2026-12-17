import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults match the design', () {
    const config = IsmLivePublisherGridConfig();
    expect(config.padding, const EdgeInsets.all(8));
    expect(config.backgroundColor, Colors.transparent);
  });

  group('IsmLivePublisherGridConfig.rowsFor', () {
    const config = IsmLivePublisherGridConfig();

    test('handles empty and single participant', () {
      expect(config.rowsFor(0), isEmpty);
      expect(config.rowsFor(1), [1]);
    });

    test('2 participants stack by default, side by side when horizontal', () {
      expect(config.rowsFor(2), [1, 1]);
      expect(
        config.copyWith(twoParticipantAxis: Axis.horizontal).rowsFor(2),
        [2],
      );
    });

    test('host gets the top row when tiles do not divide evenly', () {
      expect(config.rowsFor(3), [1, 2]);
      expect(config.rowsFor(4), [2, 2]);
      expect(config.rowsFor(5), [1, 2, 2]);
      expect(config.rowsFor(6), [2, 2, 2]);
      expect(config.rowsFor(7), [1, 3, 3]);
      expect(config.rowsFor(8), [2, 3, 3]);
      expect(config.rowsFor(9), [3, 3, 3]);
    });

    test('without focusHost the last row gets the remainder', () {
      final noFocus = config.copyWith(focusHost: false);
      expect(noFocus.rowsFor(3), [2, 1]);
      expect(noFocus.rowsFor(7), [3, 3, 1]);
    });

    test('maxColumns caps large groups', () {
      expect(config.copyWith(maxColumns: 4).rowsFor(9), [1, 4, 4]);
    });

    test('custom distribution is used when it sums to the count', () {
      final custom = config.copyWith(
        rowDistribution: (n) => n == 4 ? [1, 3] : null,
      );
      expect(custom.rowsFor(4), [1, 3]);
      expect(custom.rowsFor(3), [1, 2]);
    });

    test('invalid custom distribution falls back to default', () {
      final bad = config.copyWith(rowDistribution: (n) => [1, 1]);
      expect(bad.rowsFor(5), [1, 2, 2]);
      final zero = config.copyWith(rowDistribution: (n) => [0, n]);
      expect(zero.rowsFor(3), [1, 2]);
    });
  });
}
