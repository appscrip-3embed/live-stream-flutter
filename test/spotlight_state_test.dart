import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const host = 'host';
  const top = IsmLiveSpotlightPosition.top;
  const bottom = IsmLiveSpotlightPosition.bottom;

  group('IsmLiveSpotlightState.toRequest', () {
    test('nobody spotlighted: the host, not spotlighted', () {
      final r = const IsmLiveSpotlightState().toRequest(host);
      expect(r.memberId, host);
      expect(r.spotlighted, isFalse);
      expect(r.position, 'bottom');
    });

    test('a co-host spotlighted, on top', () {
      final r = const IsmLiveSpotlightState(spotlightId: 'a', position: top)
          .toRequest(host);
      expect(r.memberId, 'a');
      expect(r.spotlighted, isTrue);
      expect(r.position, 'top');
    });

    test('the host as spotlight id counts as nobody', () {
      final r = const IsmLiveSpotlightState(spotlightId: host).toRequest(host);
      expect(r.memberId, host);
      expect(r.spotlighted, isFalse);
    });
  });

  group('IsmLiveSpotlightState.positionFromWire', () {
    test('parses known values, case and spaces ignored', () {
      expect(IsmLiveSpotlightState.positionFromWire('top'), top);
      expect(IsmLiveSpotlightState.positionFromWire(' Bottom '), bottom);
    });

    test('null for missing or unknown values', () {
      expect(IsmLiveSpotlightState.positionFromWire(null), isNull);
      expect(IsmLiveSpotlightState.positionFromWire(''), isNull);
      expect(IsmLiveSpotlightState.positionFromWire('left'), isNull);
      expect(IsmLiveSpotlightState.positionFromWire(1), isNull);
    });
  });

  group('IsmLiveSpotlightState.applyEvent', () {
    const none = IsmLiveSpotlightState();
    const onA = IsmLiveSpotlightState(spotlightId: 'a');

    test('spotlighting a co-host sets it', () {
      expect(
        none.applyEvent(memberId: 'a', spotlighted: true, hostId: host),
        onA,
      );
    });

    test('spotlighting another co-host replaces the current one', () {
      expect(
        onA.applyEvent(memberId: 'b', spotlighted: true, hostId: host),
        const IsmLiveSpotlightState(spotlightId: 'b'),
      );
    });

    test('un-spotlighting the current co-host clears it', () {
      expect(
        onA.applyEvent(memberId: 'a', spotlighted: false, hostId: host),
        none,
      );
    });

    test('un-spotlighting someone else changes nothing', () {
      expect(
        onA.applyEvent(memberId: 'b', spotlighted: false, hostId: host),
        onA,
      );
    });

    test('the host as memberId clears, spotlighted or not', () {
      expect(
        onA.applyEvent(memberId: host, spotlighted: false, hostId: host),
        none,
      );
      expect(
        onA.applyEvent(memberId: host, spotlighted: true, hostId: host),
        none,
      );
    });

    test('a known position replaces the current one; unknown keeps it', () {
      final moved = onA.applyEvent(
        memberId: 'a',
        spotlighted: true,
        hostId: host,
        position: 'top',
      );
      expect(
          moved, const IsmLiveSpotlightState(spotlightId: 'a', position: top));
      expect(
        moved
            .applyEvent(
              memberId: 'a',
              spotlighted: true,
              hostId: host,
              position: 'diagonal',
            )
            .position,
        top,
      );
    });

    test('a layout-only change from the host keeps nobody spotlighted', () {
      final r = const IsmLiveSpotlightState().toRequest(host);
      expect(
        none.applyEvent(
          memberId: r.memberId,
          spotlighted: r.spotlighted,
          hostId: host,
          position: 'top',
        ),
        const IsmLiveSpotlightState(position: top),
      );
    });

    test('request → event round trip restores the state', () {
      const state = IsmLiveSpotlightState(spotlightId: 'c', position: top);
      final r = state.toRequest(host);
      expect(
        none.applyEvent(
          memberId: r.memberId,
          spotlighted: r.spotlighted,
          hostId: host,
          position: r.position,
        ),
        state,
      );
    });
  });
}
