part of '../live_delegate.dart';

/// Information about a single tile in the publisher grid, passed to
/// [IsmLivePublisherGridConfig.tileOverlayBuilder].
class IsmLivePublisherTileInfo {
  const IsmLivePublisherTileInfo({
    required this.index,
    required this.userId,
    required this.name,
    required this.imageUrl,
    required this.isHost,
    required this.isLocal,
  });

  /// Position of the tile in display order (`0` is the host).
  final int index;

  /// Participant identity (user id).
  final String userId;

  /// Resolved display name of the participant.
  final String name;

  /// Profile image url of the participant, empty when unknown.
  final String imageUrl;

  /// `true` when this tile belongs to the stream host.
  final bool isHost;

  /// `true` when this tile is the current device's own camera.
  final bool isLocal;
}

/// Builder for a custom widget drawn on top of a publisher tile (badges,
/// labels, mute icons, …). Return `null` to draw nothing.
typedef PublisherTileOverlayBuilder = Widget? Function(
  BuildContext context,
  IsmLivePublisherTileInfo info,
);

/// Returns how many tiles go in each row, top to bottom, for
/// [participantCount] participants. The values must add up to
/// [participantCount]; otherwise the SDK uses its default distribution.
///
/// Example: `(n) => n == 5 ? [1, 2, 2] : null`.
typedef PublisherGridRowDistribution = List<int>? Function(
  int participantCount,
);

/// Configuration of the adaptive (WhatsApp-call style) multi-participant grid.
///
/// Used only when [IsmLiveStreamScreenConfigure.useGridLayoutForMultipleParticipants]
/// is `true` and this config is passed as
/// [IsmLiveStreamScreenConfigure.publisherGridConfig]. PK battles and RTMP
/// streams keep their dedicated layouts.
///
/// Default layout (host is always first):
/// * 2 → stacked top / bottom (see [twoParticipantAxis])
/// * 3 → host full width on top, 2 below
/// * 4 → 2 × 2
/// * 5 → host on top, then 2 + 2
/// * 7+ → up to [maxColumns] per row, extra tiles share the host row
class IsmLivePublisherGridConfig {
  const IsmLivePublisherGridConfig({
    this.twoParticipantAxis = Axis.vertical,
    this.maxColumns = 3,
    this.rowDistribution,
    this.tileSpacing = 4,
    this.padding = const EdgeInsets.all(4),
    this.tileBorderRadius = 12,
    this.tileBorder,
    this.backgroundColor = Colors.black,
    this.respectStreamHeader = true,
    this.focusHost = true,
    this.hostRowFlex = 1.5,
    this.highlightHost = true,
    this.hostTileBorder,
    this.tileOverlayBuilder,
  })  : assert(maxColumns >= 2, 'maxColumns must be at least 2'),
        assert(hostRowFlex > 0, 'hostRowFlex must be positive');

  /// Layout for exactly 2 participants.
  ///
  /// [Axis.vertical] stacks them top / bottom (full width each),
  /// [Axis.horizontal] places them side by side.
  final Axis twoParticipantAxis;

  /// Maximum number of tiles in one row for large groups (7+). Minimum 2.
  final int maxColumns;

  /// Optional custom row distribution. See [PublisherGridRowDistribution].
  final PublisherGridRowDistribution? rowDistribution;

  /// Gap between tiles, horizontally and vertically.
  final double tileSpacing;

  /// Margin around the whole grid. Use a bottom value to keep the chat area
  /// clear of video tiles.
  final EdgeInsets padding;

  /// Corner radius of each tile.
  final double tileBorderRadius;

  /// Optional border drawn on every non-host tile.
  final BorderSide? tileBorder;

  /// Colour visible in the gaps between tiles and around the grid.
  final Color backgroundColor;

  /// When `true`, the grid starts below the stream header (host row, timer
  /// and description). When `false`, it starts at the top of the screen
  /// (plus [padding]) and the header overlays the video.
  final bool respectStreamHeader;

  /// When `true` and the tiles do not divide evenly into rows, the host row
  /// gets fewer tiles (so the host tile is wider), e.g. 3 → `[1, 2]`.
  /// When `false`, the last row gets fewer tiles instead, e.g. 3 → `[2, 1]`.
  final bool focusHost;

  /// Height of the host row relative to the other rows when the host is alone
  /// in it and [focusHost] is `true`. `1.0` makes all rows equal.
  final double hostRowFlex;

  /// When `true`, the host tile gets [hostTileBorder].
  final bool highlightHost;

  /// Border of the host tile when [highlightHost] is `true`. When `null`,
  /// a 2px border in the live theme primary colour is used.
  final BorderSide? hostTileBorder;

  /// Optional custom widget drawn on top of each tile.
  final PublisherTileOverlayBuilder? tileOverlayBuilder;

  IsmLivePublisherGridConfig copyWith({
    Axis? twoParticipantAxis,
    int? maxColumns,
    PublisherGridRowDistribution? rowDistribution,
    double? tileSpacing,
    EdgeInsets? padding,
    double? tileBorderRadius,
    BorderSide? tileBorder,
    Color? backgroundColor,
    bool? respectStreamHeader,
    bool? focusHost,
    double? hostRowFlex,
    bool? highlightHost,
    BorderSide? hostTileBorder,
    PublisherTileOverlayBuilder? tileOverlayBuilder,
  }) =>
      IsmLivePublisherGridConfig(
        twoParticipantAxis: twoParticipantAxis ?? this.twoParticipantAxis,
        maxColumns: maxColumns ?? this.maxColumns,
        rowDistribution: rowDistribution ?? this.rowDistribution,
        tileSpacing: tileSpacing ?? this.tileSpacing,
        padding: padding ?? this.padding,
        tileBorderRadius: tileBorderRadius ?? this.tileBorderRadius,
        tileBorder: tileBorder ?? this.tileBorder,
        backgroundColor: backgroundColor ?? this.backgroundColor,
        respectStreamHeader: respectStreamHeader ?? this.respectStreamHeader,
        focusHost: focusHost ?? this.focusHost,
        hostRowFlex: hostRowFlex ?? this.hostRowFlex,
        highlightHost: highlightHost ?? this.highlightHost,
        hostTileBorder: hostTileBorder ?? this.hostTileBorder,
        tileOverlayBuilder: tileOverlayBuilder ?? this.tileOverlayBuilder,
      );

  /// Tiles per row, top to bottom, for [participantCount] participants.
  List<int> rowsFor(int participantCount) {
    final n = participantCount;
    if (n <= 0) return const <int>[];
    if (n == 1) return const <int>[1];

    final custom = rowDistribution?.call(n);
    if (custom != null &&
        custom.isNotEmpty &&
        custom.every((c) => c > 0) &&
        custom.fold<int>(0, (a, b) => a + b) == n) {
      return List<int>.unmodifiable(custom);
    }

    if (n == 2) {
      return twoParticipantAxis == Axis.vertical
          ? const <int>[1, 1]
          : const <int>[2];
    }

    final cols = n <= 6 ? 2 : (maxColumns < 2 ? 2 : maxColumns);
    final fullRows = n ~/ cols;
    final remainder = n % cols;
    final rows = List<int>.filled(fullRows, cols, growable: true);
    if (remainder > 0) {
      if (focusHost) {
        rows.insert(0, remainder);
      } else {
        rows.add(remainder);
      }
    }
    return List<int>.unmodifiable(rows);
  }
}
