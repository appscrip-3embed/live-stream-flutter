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
    this.isSpotlight = false,
    this.isScreenShare = false,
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

  /// `true` when this tile is the big spotlight tile.
  final bool isSpotlight;

  /// `true` when this tile shows a shared screen instead of a camera.
  final bool isScreenShare;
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

/// Configuration of the spotlight co-host grid.
///
/// Used only when [IsmLiveStreamScreenConfigure.useGridLayoutForMultipleParticipants]
/// is `true` and this config is passed as
/// [IsmLiveStreamScreenConfigure.publisherGridConfig]. PK battles and RTMP
/// streams keep their dedicated layouts, and a host with no co-hosts stays
/// full screen.
///
/// Layout (see [IsmLiveSpotlightLayout]): the host (or the shared screen, or
/// the co-host a viewer tapped) fills a full-width spotlight tile at the
/// bottom of the stage; co-hosts share the strip above it in join order:
/// * 1, 2 or 3 co-hosts → one row (strip is 40% / 40% / 45% of the stage)
/// * 4, 5, 6 co-hosts → 2+2, 3+2, 3+3 (strip is 50% of the stage)
/// * more than [maxVideoTiles] co-hosts → the last slot becomes a "+N" tile;
///   co-hosts behind it stay live on audio (their video is not rendered).
///
/// Tapping a co-host puts them in the spotlight on this device only; tapping
/// "+N" opens "Everyone on this live".
class IsmLivePublisherGridConfig {
  const IsmLivePublisherGridConfig({
    this.twoParticipantAxis = Axis.vertical,
    this.maxColumns = 3,
    this.rowDistribution,
    this.tileSpacing = 4,
    this.padding = const EdgeInsets.all(8),
    this.tileBorderRadius = 12,
    this.tileBorder,
    this.backgroundColor = Colors.transparent,
    this.respectStreamHeader = true,
    this.focusHost = true,
    this.hostRowFlex = 1.5,
    this.highlightHost = true,
    this.hostTileBorder,
    this.tileOverlayBuilder,
    this.maxVideoTiles = 6,
    this.stageBottomInset,
    this.enableTapToFocus = true,
    this.showTalkingRing = true,
    this.showOverflowTile = true,
    this.enableHostControls = true,
    this.defaultSpotlightPosition = IsmLiveSpotlightPosition.bottom,
    this.sheetTheme = const IsmLiveCoHostSheetTheme(),
    this.layoutButtonBuilder,
  })  : assert(maxColumns >= 2, 'maxColumns must be at least 2'),
        assert(hostRowFlex > 0, 'hostRowFlex must be positive'),
        assert(
          maxVideoTiles >= 2 && maxVideoTiles <= 6,
          'maxVideoTiles must be between 2 and 6',
        );

  static const String _ignoredBySpotlight =
      'Ignored by the spotlight co-host layout. Kept for source compatibility.';

  /// Layout for exactly 2 participants.
  ///
  /// [Axis.vertical] stacks them top / bottom (full width each),
  /// [Axis.horizontal] places them side by side.
  @Deprecated(_ignoredBySpotlight)
  final Axis twoParticipantAxis;

  /// Maximum number of tiles in one row for large groups (7+). Minimum 2.
  @Deprecated(_ignoredBySpotlight)
  final int maxColumns;

  /// Optional custom row distribution. See [PublisherGridRowDistribution].
  @Deprecated(_ignoredBySpotlight)
  final PublisherGridRowDistribution? rowDistribution;

  /// Gap between tiles, horizontally and vertically.
  final double tileSpacing;

  /// Inset of the stage from the screen edges (and from the header and the
  /// comment box). Defaults to 8 on each side, as in the design.
  final EdgeInsets padding;

  /// Corner radius of each tile.
  final double tileBorderRadius;

  /// Optional border drawn on every non-host tile.
  final BorderSide? tileBorder;

  /// Colour visible in the gaps between tiles and around the grid. Defaults
  /// to transparent, so the stream cover (blurred banner) shows through.
  final Color backgroundColor;

  /// When `true`, the grid starts below the stream header (host row, timer
  /// and description). When `false`, it starts at the top of the screen
  /// (plus [padding]) and the header overlays the video.
  final bool respectStreamHeader;

  /// When `true` and the tiles do not divide evenly into rows, the host row
  /// gets fewer tiles (so the host tile is wider), e.g. 3 → `[1, 2]`.
  /// When `false`, the last row gets fewer tiles instead, e.g. 3 → `[2, 1]`.
  @Deprecated(_ignoredBySpotlight)
  final bool focusHost;

  /// Height of the host row relative to the other rows when the host is alone
  /// in it and [focusHost] is `true`. `1.0` makes all rows equal.
  @Deprecated(_ignoredBySpotlight)
  final double hostRowFlex;

  /// When `true`, the spotlight tile gets [hostTileBorder]. The ring marks
  /// the host and moves to whoever is in focus.
  final bool highlightHost;

  /// Border of the spotlight tile when [highlightHost] is `true`. When
  /// `null`, a 2px border in the live theme primary colour is used.
  final BorderSide? hostTileBorder;

  /// Optional custom widget drawn on top of each video tile.
  final PublisherTileOverlayBuilder? tileOverlayBuilder;

  /// Most co-host video tiles on screen (2–6). With more co-hosts than this,
  /// the last slot becomes a "+N" tile (see [showOverflowTile]).
  final int maxVideoTiles;

  /// Space kept free below the stage for the comment box and product card.
  /// When `null`, the SDK reserves the same space as its own comment box,
  /// plus the bottom safe area.
  final double? stageBottomInset;

  /// When `true`, tapping a co-host puts them in the spotlight on this
  /// device only, and tapping the spotlight again goes back to default.
  final bool enableTapToFocus;

  /// When `true`, a white ring is drawn around the tile of whoever is talking.
  final bool showTalkingRing;

  /// When `true`, co-hosts past [maxVideoTiles] are grouped in a "+N" tile
  /// that opens "Everyone on this live". When `false`, only the first
  /// [maxVideoTiles] co-hosts are shown and the rest are only heard.
  final bool showOverflowTile;

  /// When `true`, the host gets the Phase 2 controls: the Layout button
  /// (spotlight at the bottom or on top), Spotlight for everyone, Mute mic /
  /// Ask to unmute, Remove from live, and Show for co-hosts on audio.
  /// Spotlight and layout are synced to viewers through
  /// `PUT /streaming/v2/member/spotlight`; mute through `member/mute`.
  final bool enableHostControls;

  /// Where the big tile sits until the host picks a layout. Defaults to
  /// [IsmLiveSpotlightPosition.bottom].
  final IsmLiveSpotlightPosition defaultSpotlightPosition;

  /// Colours, fonts, shapes and icons of the co-host sheets (host controls,
  /// Layout sheet, "Everyone on this live", the unmute prompt) and of the
  /// Layout button. See [IsmLiveCoHostSheetTheme].
  final IsmLiveCoHostSheetTheme sheetTheme;

  /// Replaces the Layout button in the stream header. It is only built when
  /// the button would show (host, [enableHostControls], at least one
  /// co-host). Return the SDK's sheet with the `openLayoutSheet` callback.
  final IsmLiveLayoutButtonBuilder? layoutButtonBuilder;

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
    int? maxVideoTiles,
    double? stageBottomInset,
    bool? enableTapToFocus,
    bool? showTalkingRing,
    bool? showOverflowTile,
    bool? enableHostControls,
    IsmLiveSpotlightPosition? defaultSpotlightPosition,
    IsmLiveCoHostSheetTheme? sheetTheme,
    IsmLiveLayoutButtonBuilder? layoutButtonBuilder,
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
        maxVideoTiles: maxVideoTiles ?? this.maxVideoTiles,
        stageBottomInset: stageBottomInset ?? this.stageBottomInset,
        enableTapToFocus: enableTapToFocus ?? this.enableTapToFocus,
        showTalkingRing: showTalkingRing ?? this.showTalkingRing,
        showOverflowTile: showOverflowTile ?? this.showOverflowTile,
        enableHostControls: enableHostControls ?? this.enableHostControls,
        defaultSpotlightPosition:
            defaultSpotlightPosition ?? this.defaultSpotlightPosition,
        sheetTheme: sheetTheme ?? this.sheetTheme,
        layoutButtonBuilder: layoutButtonBuilder ?? this.layoutButtonBuilder,
      );

  /// Tiles per row, top to bottom, for [participantCount] participants, as
  /// used by the previous adaptive grid. The spotlight layout uses
  /// [IsmLiveSpotlightLayout] instead; this stays for source compatibility.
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

/// Where the spotlight tile sits on the stage.
enum IsmLiveSpotlightPosition {
  /// Spotlight at the bottom, co-host strip above it (default).
  bottom,

  /// Spotlight on top, co-host strip below it.
  top,
}

/// Synced big-tile state: who is spotlighted for everyone, and where the big
/// tile sits.
@immutable
class IsmLiveSpotlightState {
  const IsmLiveSpotlightState({
    this.spotlightId,
    this.position = IsmLiveSpotlightPosition.bottom,
  });

  /// Co-host in the big tile for everyone; `null` is the default (the host).
  final String? spotlightId;

  /// Where the big tile sits on the stage.
  final IsmLiveSpotlightPosition position;

  /// Value of the spotlight API's `position` field for [position].
  static String positionToWire(IsmLiveSpotlightPosition position) =>
      position.name;

  /// Parses the spotlight API's `position` field; `null` when absent or
  /// unknown, so the current position is kept.
  static IsmLiveSpotlightPosition? positionFromWire(Object? value) {
    if (value is! String) return null;
    for (final p in IsmLiveSpotlightPosition.values) {
      if (p.name == value.trim().toLowerCase()) return p;
    }
    return null;
  }

  /// The spotlight request that carries this whole state. The big-tile person
  /// is sent as `memberId` (the host when nobody is spotlighted), so every
  /// call also restates the position.
  ({String memberId, bool spotlighted, String position}) toRequest(
    String hostId,
  ) {
    final id = spotlightId;
    final on = id != null && id.isNotEmpty && id != hostId;
    return (
      memberId: on ? id : hostId,
      spotlighted: on,
      position: positionToWire(position),
    );
  }

  /// Applies a `memberSpotlightStatusChanged` event.
  ///
  /// * `spotlighted` for anyone but the host → that member is spotlighted;
  /// * otherwise, un-spotlighting the host or the current spotlight clears it
  ///   (un-spotlighting someone else changes nothing);
  /// * a known `position` replaces the current one.
  IsmLiveSpotlightState applyEvent({
    required String memberId,
    required bool spotlighted,
    required String? hostId,
    Object? position,
  }) {
    var id = spotlightId;
    if (spotlighted && memberId.isNotEmpty && memberId != hostId) {
      id = memberId;
    } else if (!spotlighted && (memberId == hostId || memberId == id)) {
      id = null;
    } else if (spotlighted && memberId == hostId) {
      id = null;
    }
    return IsmLiveSpotlightState(
      spotlightId: id,
      position: positionFromWire(position) ?? this.position,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is IsmLiveSpotlightState &&
      other.spotlightId == spotlightId &&
      other.position == position;

  @override
  int get hashCode => Object.hash(spotlightId, position);

  @override
  String toString() =>
      'IsmLiveSpotlightState(spotlightId: $spotlightId, position: $position)';
}

/// Tile rects computed by [IsmLiveSpotlightLayout.compute], relative to the
/// stage's top-left corner.
class IsmLiveSpotlightLayoutResult {
  const IsmLiveSpotlightLayoutResult({
    required this.spotlight,
    required this.strip,
  });

  /// The big, full-width tile.
  final Rect spotlight;

  /// Strip slots in reading order (left to right, top to bottom).
  final List<Rect> strip;
}

/// Pure layout math for the spotlight co-host grid. No widgets, so it can be
/// unit tested.
class IsmLiveSpotlightLayout {
  const IsmLiveSpotlightLayout._();

  /// Largest number of strip slots (co-host tiles plus the "+N" tile).
  static const int maxStripSlots = 6;

  /// Tiles per strip row for [count] strip slots: 1, 2, 3 in a row, then
  /// 2+2, 3+2, 3+3.
  static List<int> stripRows(int count) {
    if (count <= 0) return const <int>[];
    if (count <= 3) return <int>[count];
    if (count == 4) return const <int>[2, 2];
    if (count == 5) return const <int>[3, 2];
    return const <int>[3, 3];
  }

  /// Share of the stage height given to the strip for [count] strip slots.
  static double stripFraction(int count) {
    if (count <= 2) return 0.4;
    if (count == 3) return 0.45;
    return 0.5;
  }

  /// The stage, in coordinates of a full-bleed [viewport] that starts at the
  /// top of the screen: from [topPad] (below the stream header) down to
  /// [bottomInset] above the bottom edge (space for the comment box, bottom
  /// safe area included), inset by [padding].
  static Rect stageRect({
    required Size viewport,
    required double topPad,
    required EdgeInsets padding,
    required double bottomInset,
  }) {
    double atLeastOne(double v) => v < 1 ? 1.0 : v;
    final top = topPad + padding.top;
    return Rect.fromLTWH(
      padding.left,
      top,
      atLeastOne(viewport.width - padding.horizontal),
      atLeastOne(viewport.height - top - padding.bottom - bottomInset),
    );
  }

  /// Splits [stage] into the spotlight tile and [stripCount] strip slots
  /// (clamped to [maxStripSlots]), with [gap] between tiles.
  static IsmLiveSpotlightLayoutResult compute({
    required Size stage,
    required int stripCount,
    double gap = 4,
    IsmLiveSpotlightPosition position = IsmLiveSpotlightPosition.bottom,
  }) {
    final w = stage.width;
    final h = stage.height;
    final count = stripCount.clamp(0, maxStripSlots);
    if (count == 0) {
      return IsmLiveSpotlightLayoutResult(
        spotlight: Rect.fromLTWH(0, 0, w, h),
        strip: const <Rect>[],
      );
    }

    final rows = stripRows(count);
    final stripH = ((h - gap) * stripFraction(count)).roundToDouble();
    final bigH = h - stripH - gap;
    final onTop = position == IsmLiveSpotlightPosition.top;
    final bigY = onTop ? 0.0 : stripH + gap;
    final stripY = onTop ? bigH + gap : 0.0;

    final rowH = (stripH - gap * (rows.length - 1)) / rows.length;
    final strip = <Rect>[];
    for (var r = 0; r < rows.length; r++) {
      final cols = rows[r];
      final tileW = (w - gap * (cols - 1)) / cols;
      for (var c = 0; c < cols; c++) {
        strip.add(
          Rect.fromLTWH(
            c * (tileW + gap),
            stripY + r * (rowH + gap),
            tileW,
            rowH,
          ),
        );
      }
    }
    return IsmLiveSpotlightLayoutResult(
      spotlight: Rect.fromLTWH(0, bigY, w, bigH),
      strip: strip,
    );
  }

  /// How many co-hosts get a video tile out of [coHostCount].
  ///
  /// With an overflow tile, past [maxVideoTiles] the last slot is the "+N"
  /// tile, so one fewer co-host is shown.
  static int videoTileCount(
    int coHostCount, {
    int maxVideoTiles = maxStripSlots,
    bool showOverflowTile = true,
  }) {
    if (coHostCount <= maxVideoTiles) return coHostCount;
    return showOverflowTile ? maxVideoTiles - 1 : maxVideoTiles;
  }

  /// Who keeps a video tile, given everyone in join order ([order]) and who
  /// had one before ([previous]).
  ///
  /// People who left are dropped; when there are too many, the last ones go
  /// (never [keep]); free slots are filled in join order. Nobody already on
  /// screen is reordered.
  static List<T> reconcileStage<T>({
    required List<T> order,
    required List<T> previous,
    required int capacity,
    T? keep,
  }) {
    final stage = previous.where(order.contains).toList();
    while (stage.length > capacity && stage.isNotEmpty) {
      var j = stage.length - 1;
      while (j > 0 && stage[j] == keep) {
        j--;
      }
      stage.removeAt(j);
    }
    for (var i = 0; i < order.length && stage.length < capacity; i++) {
      if (!stage.contains(order[i])) stage.add(order[i]);
    }
    return stage;
  }

  /// Puts [id] on screen by giving it the last slot that isn't [protect].
  /// Returns [stage] unchanged when [id] is already on it or it is empty.
  static List<T> ensureOnStage<T>(List<T> stage, T id, {T? protect}) {
    if (stage.contains(id) || stage.isEmpty) return stage;
    final next = List<T>.of(stage);
    var j = next.length - 1;
    while (j > 0 && next[j] == protect) {
      j--;
    }
    next[j] = id;
    return next;
  }
}
