import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter_test/flutter_test.dart';

class _JoinHarness with StreamJoinMixin {}

void main() {
  const idWithInnerZeros = '6b2acaaf497d000001ebab5a';
  const unscheduledId = '6b2aadd1497d000001c25004';
  const placeholderId = '000000000000000000000000';

  group('IsmLiveStreamId.isValid', () {
    test('accepts ObjectIds that contain or start with zeros', () {
      expect(IsmLiveStreamId.isValid(idWithInnerZeros), isTrue);
      expect(IsmLiveStreamId.isValid(unscheduledId), isTrue);
      expect(IsmLiveStreamId.isValid('000001af497d000001ebab5a'), isTrue);
    });

    test('rejects null, blank and placeholder ids', () {
      expect(IsmLiveStreamId.isValid(null), isFalse);
      expect(IsmLiveStreamId.isValid(''), isFalse);
      expect(IsmLiveStreamId.isValid('  '), isFalse);
      expect(IsmLiveStreamId.isValid(placeholderId), isFalse);
    });
  });

  group('isScheduleStreamNotStartedYet', () {
    bool notStarted({required bool? scheduled, required String? streamId}) =>
        _JoinHarness().isScheduleStreamNotStartedYet(
          IsmLiveStreamDataModel(
            isScheduledStream: scheduled,
            streamId: streamId,
            products: const [],
          ),
        );

    test('false for a started scheduled stream with 0000 in its id', () {
      expect(notStarted(scheduled: true, streamId: idWithInnerZeros), isFalse);
    });

    test('true for a scheduled stream without a real id', () {
      for (final id in [null, '', placeholderId]) {
        expect(notStarted(scheduled: true, streamId: id), isTrue,
            reason: '$id');
      }
    });

    test('false for streams that are not scheduled', () {
      expect(notStarted(scheduled: false, streamId: unscheduledId), isFalse);
      expect(notStarted(scheduled: null, streamId: unscheduledId), isFalse);
      expect(notStarted(scheduled: false, streamId: null), isFalse);
    });
  });
}
