import 'dart:async';
import 'dart:math';

import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:livekit_client/livekit_client.dart'
    show LocalParticipant, Participant;

String _participantProfileImageUrl(
    IsmLiveStreamController controller, int index) {
  for (final element in controller.streamMembersList) {
    if (element.userId ==
        controller.participantList[index].participant.identity) {
      return element.userProfileImageUrl;
    }
  }
  return '';
}

String _participantFullName(IsmLiveStreamController controller, int index) {
  final participant = controller.participantList[index].participant;
  return ParticipantWidget.resolvedDisplayNameForParticipant(participant);
}

String _profileImageUrlForIdentity(
  IsmLiveStreamController controller,
  String identity,
) {
  for (final element in controller.streamMembersList) {
    if (element.userId == identity) {
      return element.userProfileImageUrl;
    }
  }
  return '';
}

bool _isSameParticipantTrack(
  IsmLiveParticipantTrack a,
  IsmLiveParticipantTrack b,
) =>
    a.participant.identity == b.participant.identity &&
    a.isScreenShare == b.isScreenShare;

/// RTMP gamer layout: game / host feed on top, co-publishers below.
IsmLiveParticipantTrack? _rtmpMainTrack(IsmLiveStreamController controller) {
  final tracks = controller.participantTracks;
  if (tracks.isEmpty) {
    return null;
  }

  final hostId = controller.hostDetails?.userId;

  if (hostId != null) {
    for (final track in tracks) {
      if (track.participant.identity == hostId && track.isScreenShare) {
        return track;
      }
    }
  }

  for (final track in tracks) {
    if (track.isScreenShare) {
      return track;
    }
  }

  if (hostId != null) {
    for (final track in tracks) {
      if (track.participant.identity == hostId && !track.isScreenShare) {
        return track;
      }
    }
  }

  return tracks.first;
}

List<IsmLiveParticipantTrack> _rtmpCoPublisherTracks(
  IsmLiveStreamController controller,
  IsmLiveParticipantTrack mainTrack,
) =>
    controller.participantTracks
        .where((track) => !_isSameParticipantTrack(track, mainTrack))
        .toList();

String _rtmpProfileImageUrl(
  IsmLiveStreamController controller,
  IsmLiveParticipantTrack track,
) {
  final hostId = controller.hostDetails?.userId;
  if (hostId != null && track.participant.identity == hostId) {
    return controller.hostDetails?.userProfileImageUrl ?? '';
  }
  return _profileImageUrlForIdentity(controller, track.participant.identity);
}

Widget _multiParticipantTile(
  IsmLiveStreamController controller,
  int index, {
  required int participantCount,
}) {
  final base = ParticipantWidget.widgetFor(
    controller.participantList[index],
    imageUrl: _participantProfileImageUrl(controller, index),
    isFirstIndex: index == 0,
    isViewer: !(controller.userRole?.isHost ?? false) &&
        !(controller.userRole?.isPkGuest ?? false) &&
        (controller.pkStages?.isPkStart ?? false),
    isHost: index == 0,
    showStatsLayer: controller.isPk,
    isWinner: controller.pkWinnerId ==
        controller.participantList[index].participant.identity,
    isbattleFinish: (controller.pkStages?.isPkStop ?? false) &&
        controller.pkWinnerId != null,
  );

  final showName = IsmLiveDelegate.streamScreenConfigure
          .resolvedShowParticipantFullNamesInPublisherGrid &&
      participantCount > 1 &&
      !controller.isPk;
  if (!showName) {
    return base;
  }

  final fullName = _participantFullName(controller, index);
  if (fullName.isEmpty) {
    return base;
  }

  return Stack(
    fit: StackFit.expand,
    clipBehavior: Clip.hardEdge,
    children: [
      base,
      Positioned(
        left: IsmLiveDimens.eight,
        right: IsmLiveDimens.eight,
        bottom: IsmLiveDimens.eight,
        child: Align(
          alignment: Alignment.bottomLeft,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(IsmLiveDimens.four),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: IsmLiveDimens.eight,
                vertical: IsmLiveDimens.four,
              ),
              child: Text(
                fullName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.left,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: IsmLiveDimens.twelve,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

Color _multiParticipantGridLineColor(BuildContext context) {
  final themeColor = context.liveTheme?.primaryColor ?? IsmLiveColors.primary;
  return themeColor.withValues(alpha: 0.35);
}

/// 1sp grid lines between multi-participant tiles (no spacing gap).
Widget _multiParticipantGridTile(
  BuildContext context,
  Widget child, {
  required int index,
  required int crossCount,
  required int participantCount,
}) {
  final row = index ~/ crossCount;
  final col = index % crossCount;
  final lineWidth = IsmLiveDimens.one;
  final lineColor = _multiParticipantGridLineColor(context);

  return DecoratedBox(
    decoration: BoxDecoration(
      border: Border(
        top: row == 0
            ? BorderSide(color: lineColor, width: lineWidth)
            : BorderSide.none,
        left: col == 0
            ? BorderSide(color: lineColor, width: lineWidth)
            : BorderSide.none,
        right: BorderSide(color: lineColor, width: lineWidth),
        bottom: BorderSide(color: lineColor, width: lineWidth),
      ),
    ),
    child: child,
  );
}

class IsmLivePublisherGrid extends StatelessWidget {
  const IsmLivePublisherGrid({
    super.key,
    required this.streamImage,
    this.isInteractive = false,
    this.isSchedule = false,
  });

  final String streamImage;
  final bool isInteractive;
  final bool isSchedule;

  static const String updateId = 'publisher-grid';

  /// Lets the spotlight co-host grid handle a tap at [globalPosition] (focus
  /// a co-host, open "+N", go back to default). Returns `false` when no
  /// spotlight grid is on screen or the tap is not on one of its tiles, so
  /// the caller can handle it as before.
  static bool handleTap(Offset globalPosition) =>
      _SpotlightPublisherGridState._active?._handleTap(globalPosition) ??
      false;

  /// Lower bound on grid height as a fraction of available viewport below the top inset.
  /// Pairs with 16:9 intrinsic sizing: common live apps use large tiles for few hosts
  /// (side-by-side ~half screen for 2) and scale up as the grid grows (2×2, 3×3, …).
  static double _minHeightFractionForParticipantCount(int count) {
    assert(count >= 2);
    if (count == 2) return 0.5;
    if (count == 3) return 1.0 / 3.0;
    if (count == 4) return 0.48;
    if (count <= 6) return 0.52;
    if (count <= 9) return 0.58;
    return 0.68;
  }

  /// Extra top inset so the multi-participant grid clears the stream header
  /// description. [IsmLiveDimens.hundred] already reserves host row + timer +
  /// ~one description line; add height for additional collapsed lines only.
  static double extraTopPaddingForStreamDescription(
    BuildContext context,
    String description,
    double layoutWidth,
  ) {
    final text = description.trim();
    if (text.isEmpty || layoutWidth <= 0) {
      return 0;
    }

    final style = Theme.of(context).textTheme.bodySmall;
    if (style == null) {
      return 0;
    }

    final textDirection = Directionality.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final locale = Localizations.maybeLocaleOf(context);
    // Matches [_ExpandableDescription] horizontal margin in stream header.
    final contentWidth = max(1.0, layoutWidth - IsmLiveDimens.ten * 2);

    double measureHeight(String sample, {int? maxLines}) {
      final painter = TextPainter(
        text: TextSpan(text: sample, style: style),
        textDirection: textDirection,
        maxLines: maxLines,
        textScaler: textScaler,
        locale: locale,
      );
      painter.layout(maxWidth: contentWidth);
      return painter.height;
    }

    // Header shows up to two lines before "View more".
    final descriptionHeight = measureHeight(text, maxLines: 2);
    final singleLineHeight = measureHeight('Ag', maxLines: 1);
    final extraLines = descriptionHeight - singleLineHeight;
    if (extraLines <= 0) {
      return 0;
    }

    // Small buffer for spacing between timer row and description block.
    return extraLines + IsmLiveDimens.eight;
  }

  /// [Align.alignment] Y for overlays centered in the video region below the
  /// stream header (0 = screen center, positive = slightly lower).
  static double contentCenterAlignmentY(
    BuildContext context, {
    required String description,
    required double layoutHeight,
    required double layoutWidth,
  }) {
    if (layoutHeight <= 0) {
      return 0;
    }
    final descriptionExtra = IsmLiveApp.showStreamHeader
        ? extraTopPaddingForStreamDescription(
            context,
            description,
            layoutWidth,
          )
        : 0.0;
    final topInset = IsmLiveDimens.eighty + descriptionExtra;
    return (topInset / layoutHeight).clamp(0.0, 0.5);
  }

  @override
  Widget build(BuildContext context) => GetBuilder<IsmLiveStreamController>(
        id: updateId,
        builder: (controller) => Obx(
          () {
            late final Widget child;
            if (controller.isRtmp) {
              child = controller.participantTracks.isNotEmpty
                  ? const _RtmlView()
                  : NoVideoWidget(
                      imageUrl: controller.hostDetails?.image ?? streamImage,
                      name: controller.hostDetails?.name ?? '',
                      showConnectingState: controller.isViewerJoiningStream,
                      connectingText: context.liveTranslations
                              ?.streamTranslations?.connectingToLiveStream ??
                          IsmLiveStrings.connectingToLiveStream,
                      initials: controller.hostDetails?.profileInitials,
                    );
            } else if (controller.participantTracks.isEmpty) {
              final streamIdOkForScheduled =
                  !isSchedule || IsmLiveStreamId.isValid(controller.streamId);
              child = streamIdOkForScheduled
                  ? NoVideoWidget(
                      imageUrl: controller.hostDetails?.image ?? streamImage,
                      name: controller.hostDetails?.name ?? '',
                      showConnectingState: controller.isViewerJoiningStream,
                      connectingText: context.liveTranslations
                              ?.streamTranslations?.connectingToLiveStream ??
                          IsmLiveStrings.connectingToLiveStream,
                      initials: controller.hostDetails?.profileInitials,
                    )
                  : const SizedBox.shrink();
            } else if (controller.participantTracks.length == 1) {
              child = InteractiveViewer(
                maxScale: isInteractive ? 3 : 1,
                panEnabled: isInteractive,
                scaleEnabled: isInteractive,
                child: SizedBox.expand(
                  child: ParticipantWidget.widgetFor(
                    controller.participantTracks.first,
                    imageUrl: controller.hostDetails?.userProfileImageUrl,
                    showStatsLayer: false,
                    showFullVideo: isInteractive,
                  ),
                ),
              );
            } else {
              child = LayoutBuilder(
                builder: (context, constraints) {
                  final participantCount = controller.participantTracks.length;

                  if (!IsmLiveDelegate.streamScreenConfigure
                      .resolvedUseGridLayoutForMultipleParticipants) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: List<Widget>.generate(
                        participantCount,
                        (index) => Expanded(
                          child: _multiParticipantTile(
                            controller,
                            index,
                            participantCount: participantCount,
                          ),
                        ),
                      ),
                    );
                  }

                  final gridConfig =
                      IsmLiveDelegate.streamScreenConfigure.publisherGridConfig;
                  // Spotlight co-host grid. PK keeps the side-by-side grid: its
                  // V/S intro animation and centre overlays assume two equal
                  // columns.
                  if (gridConfig != null && !controller.isPk) {
                    return _SpotlightPublisherGrid(
                      controller: controller,
                      config: gridConfig,
                      constraints: constraints,
                    );
                  }

                  final (:topPad, :layoutViewportHeight) = _gridViewport(
                    context,
                    controller,
                    constraints,
                    respectStreamHeader: true,
                  );

                  final maxGridHeight = max(1.0, layoutViewportHeight - topPad);
                  final crossCount = participantCount < 3 ? 2 : 3;
                  final rowCount =
                      (participantCount + crossCount - 1) ~/ crossCount;
                  const crossSpacing = 0.0;
                  const mainSpacing = 0.0;
                  final crossExtent =
                      (constraints.maxWidth - (crossCount - 1) * crossSpacing) /
                          crossCount;
                  // Prefer 16:9 tiles, but enforce a minimum grid height by participant
                  // count so 1×2 / 2×2 / 3×3 style layouts stay readable on phones.
                  const videoTileAspectRatio = 16.0 / 9.0;
                  final idealMainExtent = crossExtent / videoTileAspectRatio;
                  final intrinsicGridHeight =
                      rowCount * idealMainExtent + (rowCount - 1) * mainSpacing;
                  final minDesiredHeight = maxGridHeight *
                      _minHeightFractionForParticipantCount(participantCount);
                  final gridHeight = min(
                    max(intrinsicGridHeight, minDesiredHeight),
                    maxGridHeight,
                  );
                  final mainExtent =
                      (gridHeight - (rowCount - 1) * mainSpacing) / rowCount;
                  // childAspectRatio = cross/main. An upper clamp (e.g. 4.0) made
                  // cells taller than [mainExtent], clipping the last row when
                  // height is tight (IME). Keep only a small positive floor.
                  final aspectRatio = max(crossExtent / mainExtent, 0.02);

                  return Align(
                    alignment: Alignment.topCenter,
                    child: UnconstrainedBox(
                      constrainedAxis: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: SizedBox(
                        width: constraints.maxWidth,
                        height: layoutViewportHeight,
                        child: Padding(
                          padding: EdgeInsets.only(top: topPad),
                          child: SizedBox(
                            width: constraints.maxWidth,
                            height: gridHeight,
                            child: GridView.builder(
                              restorationId: '',
                              itemCount: participantCount,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossCount,
                                mainAxisSpacing: mainSpacing,
                                crossAxisSpacing: crossSpacing,
                                childAspectRatio: aspectRatio,
                              ),
                              itemBuilder: (context, index) =>
                                  _multiParticipantGridTile(
                                context,
                                _multiParticipantTile(
                                  controller,
                                  index,
                                  participantCount: participantCount,
                                ),
                                index: index,
                                crossCount: crossCount,
                                participantCount: participantCount,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            }
            return SizedBox.expand(child: child);
          },
        ),
      );
}

/// Top inset and IME-safe viewport height shared by the multi-participant grids.
///
/// The grids are drawn from the top of the screen (the stream body's
/// [SafeArea] is off). With [fullBleed] the viewport is the whole screen
/// height, so callers reserve the safe areas themselves; without it the
/// height is capped at the screen minus both safe areas (legacy grid).
({double topPad, double layoutViewportHeight}) _gridViewport(
  BuildContext context,
  IsmLiveStreamController controller,
  BoxConstraints constraints, {
  required bool respectStreamHeader,
  bool fullBleed = false,
}) {
  final descriptionExtraTopPad =
      respectStreamHeader && IsmLiveApp.showStreamHeader
          ? IsmLivePublisherGrid.extraTopPaddingForStreamDescription(
              context,
              controller.descriptionController.text,
              constraints.maxWidth,
            )
          : 0.0;
  final topPad = respectStreamHeader
      ? IsmLiveDimens.hundredTen + descriptionExtraTopPad
      : 0.0;

  final mq = MediaQuery.of(context);
  final imeBottom = mq.viewInsets.bottom;
  final viewportCap = max(
    1.0,
    fullBleed ? mq.size.height : mq.size.height - mq.viewPadding.vertical,
  );
  // Ancestors may shrink [constraints.maxHeight] when the IME is open.
  // Use full-viewport height for grid math so tiles match the full-bleed
  // video layer; [UnconstrainedBox] lets this paint past the shrunk layout
  // box when needed (stream Stack uses [Clip.none]).
  final layoutViewportHeight = min(
    constraints.maxHeight + imeBottom,
    viewportCap,
  );
  return (topPad: topPad, layoutViewportHeight: layoutViewportHeight);
}

/// Design blue used for the HOST badge and the spotlight ring when the app
/// sets no live theme primary colour.
const Color _spotlightAccent = Color(0xFF006CD8);

const Duration _tileMove = Duration(milliseconds: 240);
const Duration _tileFadeIn = Duration(milliseconds: 180);
const Duration _tileFadeOut = Duration(milliseconds: 150);
const Duration _ringFade = Duration(milliseconds: 150);

String _trackKey(IsmLiveParticipantTrack t) =>
    '${t.participant.identity}|${t.isScreenShare ? 1 : 0}';

/// Same rule as [ParticipantWidget]'s mic-off badge: no audio means muted.
bool _isMicMuted(Participant participant) {
  final pubs = participant.audioTrackPublications;
  if (pubs.isEmpty) return true;
  final pub = pubs.first;
  return pub.track?.muted ?? pub.muted;
}

bool _isTalking(Participant participant) =>
    participant.isSpeaking && !_isMicMuted(participant);

Color _spotlightAccentColor(BuildContext context) =>
    context.liveTheme?.primaryColor ?? _spotlightAccent;

/// The track that holds the spotlight by default: a shared screen (the
/// host's first), else the host's camera, else the first track.
IsmLiveParticipantTrack _defaultSpotlightTrack(
  List<IsmLiveParticipantTrack> tracks,
  String? hostId,
) {
  IsmLiveParticipantTrack? hostScreen;
  IsmLiveParticipantTrack? anyScreen;
  IsmLiveParticipantTrack? hostCamera;
  for (final t in tracks) {
    final isHost = hostId != null && t.participant.identity == hostId;
    if (t.isScreenShare) {
      if (isHost) hostScreen ??= t;
      anyScreen ??= t;
    } else if (isHost) {
      hostCamera ??= t;
    }
  }
  return hostScreen ?? anyScreen ?? hostCamera ?? tracks.first;
}

/// Spotlight co-host grid: one full-width spotlight tile at the bottom of the
/// stage and a strip of co-host tiles above it, with a "+N" tile for anyone
/// past [IsmLivePublisherGridConfig.maxVideoTiles]. Configured via
/// [IsmLivePublisherGridConfig]; see [IsmLiveSpotlightLayout] for the math.
///
/// Focus (tapping a co-host) only changes this device's screen.
class _SpotlightPublisherGrid extends StatefulWidget {
  const _SpotlightPublisherGrid({
    required this.controller,
    required this.config,
    required this.constraints,
  });

  final IsmLiveStreamController controller;
  final IsmLivePublisherGridConfig config;
  final BoxConstraints constraints;

  @override
  State<_SpotlightPublisherGrid> createState() =>
      _SpotlightPublisherGridState();
}

class _SpotlightPublisherGridState extends State<_SpotlightPublisherGrid> {
  /// The grid on screen, for [IsmLivePublisherGrid.handleTap]. Only the
  /// active stream page renders a grid.
  static _SpotlightPublisherGridState? _active;

  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _pillKey = GlobalKey();

  /// Co-host track keys with a video tile, in slot order.
  List<String> _stage = <String>[];

  /// Track this device put in the big tile (viewer tap-to-focus), if any.
  /// May be the host's own track when a co-host is spotlighted for everyone.
  String? _focusKey;

  /// Co-host spotlighted for everyone by the host (synced), as a track key.
  String? _syncedKey;

  /// The host gets the Phase 2 controls instead of tap-to-focus.
  bool get _hostControls =>
      widget.config.enableHostControls && widget.controller.isHost;

  String? get _hostId =>
      widget.controller.hostDetails?.userId ??
      (widget.controller.isHost ? widget.controller.user?.userId : null);

  static String _identityOfKey(String key) => key.split('|').first;

  // Target rects of the last build, in stack coordinates.
  Rect? _spotlightRect;
  final Map<String, Rect> _stripRects = <String, Rect>{};
  Rect? _overflowRect;
  String? _defaultKey;

  /// Rects of tiles currently fading out, by track key.
  final Map<String, Rect> _leaving = <String, Rect>{};
  Map<String, Rect> _lastTileRects = <String, Rect>{};
  final List<Timer> _timers = <Timer>[];
  bool _built = false;

  @override
  void initState() {
    super.initState();
    _active = this;
  }

  @override
  void dispose() {
    if (identical(_active, this)) _active = null;
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  bool _handleTap(Offset globalPosition) {
    final box = _stackKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final local = box.globalToLocal(globalPosition);
    if (!(Offset.zero & box.size).contains(local)) return false;

    final pill = _pillKey.currentContext?.findRenderObject();
    final pillShown = _hostControls ? _syncedKey != null : _focusKey != null;
    if (pillShown &&
        pill is RenderBox &&
        pill.attached &&
        pill.hasSize &&
        (pill.localToGlobal(Offset.zero) & pill.size)
            .contains(globalPosition)) {
      if (_hostControls) {
        unawaited(widget.controller.setSpotlight(null));
      } else {
        _setFocus(null);
      }
      return true;
    }

    if (_overflowRect?.contains(local) ?? false) {
      _openPeopleSheet();
      return true;
    }

    if (_hostControls) {
      for (final entry in _stripRects.entries) {
        if (!entry.value.contains(local)) continue;
        if (_identityOfKey(entry.key) == _hostId) {
          // The host's own small tile: back to default if someone is
          // spotlighted, otherwise let the tap toggle the overlays.
          if (_syncedKey == null) return false;
          unawaited(widget.controller.setSpotlight(null));
          return true;
        }
        _openManageSheet(entry.key);
        return true;
      }
      if (_syncedKey != null && (_spotlightRect?.contains(local) ?? false)) {
        unawaited(widget.controller.setSpotlight(null));
        return true;
      }
      return false;
    }

    if (!widget.config.enableTapToFocus) return false;

    final baseKey = _syncedKey ?? _defaultKey;
    for (final entry in _stripRects.entries) {
      if (entry.value.contains(local)) {
        _setFocus(entry.key == baseKey ? null : entry.key);
        return true;
      }
    }

    // Tapping the spotlight while focused goes back to default; otherwise
    // the tap falls through to the overlay toggle as before.
    if (_focusKey != null && (_spotlightRect?.contains(local) ?? false)) {
      _setFocus(null);
      return true;
    }
    return false;
  }

  void _setFocus(String? key) {
    if (!mounted || key == _focusKey) return;
    setState(() => _focusKey = key);
  }

  void _openPeopleSheet() {
    final controller = widget.controller;
    final tracks = controller.participantList;
    if (tracks.isEmpty) return;
    final hostId = _hostId;
    final hostControls = _hostControls;
    final defaultTrack = _defaultSpotlightTrack(tracks, hostId);
    final defaultKey = _trackKey(defaultTrack);
    final onScreenKeys = {defaultKey, ..._stage};

    IsmLiveCoHostPeopleEntry entry(IsmLiveParticipantTrack t) {
      final key = _trackKey(t);
      final isHost = hostId != null && t.participant.identity == hostId;
      return IsmLiveCoHostPeopleEntry(
        participant: t.participant,
        name: ParticipantWidget.resolvedDisplayNameForParticipant(
          t.participant,
        ),
        imageUrl: _rtmpProfileImageUrl(controller, t),
        isHost: isHost,
        isScreenShare: t.isScreenShare,
        onScreen: onScreenKeys.contains(key),
        isWatching: !hostControls && key == _focusKey,
        onWatch: hostControls || key == (_syncedKey ?? defaultKey)
            ? null
            : () => _watch(key),
        onShow: hostControls && !isHost && !onScreenKeys.contains(key)
            ? () => _openSwapSheet(key)
            : null,
        onManage: hostControls && !isHost ? () => _openManageSheet(key) : null,
      );
    }

    final onScreen = <IsmLiveCoHostPeopleEntry>[
      entry(defaultTrack),
      for (final t in tracks)
        if (_trackKey(t) != defaultKey && onScreenKeys.contains(_trackKey(t)))
          entry(t),
    ];
    final onAudio = <IsmLiveCoHostPeopleEntry>[
      for (final t in tracks)
        if (!onScreenKeys.contains(_trackKey(t))) entry(t),
    ];

    unawaited(
      IsmLiveUtility.openBottomSheet<void>(
        IsmLiveCoHostPeopleSheet(onScreen: onScreen, onAudio: onAudio),
        isScrollController: true,
      ),
    );
  }

  /// Puts [key] in the spotlight on this device. Someone on audio takes the
  /// last strip slot for this device only.
  void _watch(String key) {
    if (!mounted) return;
    final present =
        widget.controller.participantList.any((t) => _trackKey(t) == key);
    if (!present) return;
    setState(() => _focusKey = key);
  }

  IsmLiveParticipantTrack? _trackFor(String key) {
    for (final t in widget.controller.participantList) {
      if (_trackKey(t) == key) return t;
    }
    return null;
  }

  /// Host: Spotlight for everyone, Mute mic / Ask to unmute, Remove.
  void _openManageSheet(String key) {
    final track = _trackFor(key);
    if (track == null) return;
    final controller = widget.controller;
    final identity = track.participant.identity;
    final name = ParticipantWidget.resolvedDisplayNameForParticipant(
      track.participant,
    );
    final spotlighted = controller.spotlightIdentity == identity;
    unawaited(
      IsmLiveUtility.openBottomSheet<void>(
        IsmLiveCoHostManageSheet(
          participant: track.participant,
          name: name,
          imageUrl: _rtmpProfileImageUrl(controller, track),
          onScreen: _stage.contains(key) || key == _syncedKey,
          isSpotlighted: spotlighted,
          onToggleSpotlight: () =>
              unawaited(controller.setSpotlight(spotlighted ? null : identity)),
          onMute: () => unawaited(controller.muteCoHost(identity, name: name)),
          onAskToUnmute: () =>
              unawaited(controller.askToUnmute(identity, name: name)),
          onRemove: () {
            final streamId = controller.streamId;
            if (streamId == null) return;
            unawaited(
              controller.removeMember(streamId: streamId, memberId: identity),
            );
          },
        ),
        isScrollController: true,
      ),
    );
  }

  /// Host: "Show X on screen" asks who moves to audio. Local to this device.
  void _openSwapSheet(String inKey) {
    final track = _trackFor(inKey);
    if (track == null) return;
    final controller = widget.controller;
    final options = <IsmLiveCoHostSwapOption>[
      for (final k in _stage)
        if (k != _syncedKey && _identityOfKey(k) != _hostId)
          if (_trackFor(k) case final t?)
            IsmLiveCoHostSwapOption(
              participant: t.participant,
              name: ParticipantWidget.resolvedDisplayNameForParticipant(
                t.participant,
              ),
              imageUrl: _rtmpProfileImageUrl(controller, t),
              onMoveToAudio: () => _showInPlaceOf(inKey, k),
            ),
    ];
    if (options.isEmpty) return;
    unawaited(
      IsmLiveUtility.openBottomSheet<void>(
        IsmLiveCoHostSwapSheet(
          name: ParticipantWidget.resolvedDisplayNameForParticipant(
            track.participant,
          ),
          options: options,
          onBack: _openPeopleSheet,
        ),
        isScrollController: true,
      ),
    );
  }

  /// Puts [inKey] (on audio) in [outKey]'s strip slot on this device only.
  /// The co-host spotlighted for everyone is never moved out.
  void _showInPlaceOf(String inKey, String outKey) {
    if (!mounted || outKey == _syncedKey) return;
    if (!_stage.contains(outKey) || _stage.contains(inKey)) return;
    setState(() {
      _stage = [for (final k in _stage) k == outKey ? inKey : k];
    });
  }

  void _scheduleLeaveCleanup(String key) {
    late final Timer timer;
    timer = Timer(_tileFadeOut + const Duration(milliseconds: 30), () {
      _timers.remove(timer);
      if (!mounted) return;
      setState(() => _leaving.remove(key));
    });
    _timers.add(timer);
  }

  Widget _tile(
    BuildContext context,
    IsmLiveParticipantTrack track, {
    required bool isSpotlight,
    required int index,
    required bool showLabels,
    bool labelOnTop = false,
    bool showMore = false,
  }) {
    final controller = widget.controller;
    final config = widget.config;
    final participant = track.participant;
    final hostId = _hostId;
    final isHost = hostId != null && participant.identity == hostId;
    final name = ParticipantWidget.resolvedDisplayNameForParticipant(
      participant,
    );
    final imageUrl = _rtmpProfileImageUrl(controller, track);

    Widget video = ParticipantWidget.widgetFor(
      track,
      imageUrl: imageUrl,
      showStatsLayer: false,
      showFullVideo: track.isScreenShare,
      isHost: isHost && !track.isScreenShare,
      isFirstIndex: index == 0,
      showCenteredMuteBadge: !showLabels,
      cameraOffCaption: IsmLiveStrings.cameraOff,
    );

    final overlayBuilder = config.tileOverlayBuilder;
    if (overlayBuilder != null) {
      final overlay = overlayBuilder(
        context,
        IsmLivePublisherTileInfo(
          index: index,
          userId: participant.identity,
          name: name,
          imageUrl: imageUrl,
          isHost: isHost,
          isLocal: participant is LocalParticipant,
          isSpotlight: isSpotlight,
          isScreenShare: track.isScreenShare,
        ),
      );
      if (overlay != null) {
        video = Stack(fit: StackFit.expand, children: [video, overlay]);
      }
    }

    return _SpotlightTile(
      participant: participant,
      config: config,
      isSpotlight: isSpotlight,
      showLabel: showLabels && name.isNotEmpty,
      name: name,
      isHostBadge: isHost && !track.isScreenShare,
      labelOnTop: labelOnTop,
      showMore: showMore,
      child: video,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final config = widget.config;
    final constraints = widget.constraints;
    final tracks = controller.participantList;
    if (tracks.isEmpty) return const SizedBox.shrink();

    final hostId = _hostId;
    final hostControls = _hostControls;
    final defaultTrack = _defaultSpotlightTrack(tracks, hostId);
    final defaultKey = _trackKey(defaultTrack);
    final byKey = <String, IsmLiveParticipantTrack>{
      for (final t in tracks) _trackKey(t): t,
    };
    final indexOf = <String, int>{
      for (var i = 0; i < tracks.length; i++) _trackKey(tracks[i]): i,
    };

    // Co-hosts (and the host's camera while a screen is shared) in join order.
    final others = <String>[
      for (final t in tracks)
        if (_trackKey(t) != defaultKey) _trackKey(t),
    ];

    // Big tile: the viewer's own focus, else the co-host the host spotlighted
    // for everyone, else the default (host / shared screen).
    final syncedId = controller.spotlightIdentity;
    final syncedCandidate = syncedId == null ? null : '$syncedId|0';
    final syncedKey = syncedCandidate != null &&
            syncedCandidate != defaultKey &&
            byKey.containsKey(syncedCandidate)
        ? syncedCandidate
        : null;
    _syncedKey = syncedKey;
    final baseKey = syncedKey ?? defaultKey;
    if (hostControls ||
        (_focusKey != null &&
            (!byKey.containsKey(_focusKey) || _focusKey == baseKey))) {
      _focusKey = null;
    }
    final mainKey = _focusKey ?? baseKey;
    final overrideKey = mainKey == defaultKey ? null : mainKey;
    final capacity = IsmLiveSpotlightLayout.videoTileCount(
      others.length,
      maxVideoTiles: config.maxVideoTiles,
      showOverflowTile: config.showOverflowTile,
    );
    var stage = IsmLiveSpotlightLayout.reconcileStage<String>(
      order: others,
      previous: _stage,
      capacity: capacity,
      keep: overrideKey ?? syncedKey,
    );
    if (overrideKey != null) {
      stage = IsmLiveSpotlightLayout.ensureOnStage<String>(
        stage,
        overrideKey,
        protect: syncedKey == overrideKey ? null : syncedKey,
      );
    }
    _stage = stage;
    _defaultKey = defaultKey;

    final offStage = <String>[
      for (final k in others)
        if (!stage.contains(k)) k,
    ];
    final showOverflow = config.showOverflowTile && offStage.isNotEmpty;
    final spotlightKey = mainKey;
    final stripKeys = <String>[
      for (final k in stage) k == overrideKey ? defaultKey : k,
    ];
    final position = controller.spotlightPosition;

    // Stage: between the header and the comment box.
    final (:topPad, :layoutViewportHeight) = _gridViewport(
      context,
      controller,
      constraints,
      respectStreamHeader: config.respectStreamHeader,
      fullBleed: true,
    );
    final mq = MediaQuery.of(context);
    // The comment box sits in a SafeArea(top: false): it reserves its own
    // height plus the bottom safe area, measured from the screen bottom.
    final bottomInset = config.stageBottomInset ??
        (IsmLiveDimens.sixty + mq.viewPadding.bottom);
    final stageRect = IsmLiveSpotlightLayout.stageRect(
      viewport: Size(constraints.maxWidth, layoutViewportHeight),
      topPad: topPad,
      padding: config.padding,
      bottomInset: bottomInset,
    );
    final stageOrigin = stageRect.topLeft;
    final layout = IsmLiveSpotlightLayout.compute(
      stage: stageRect.size,
      stripCount: stripKeys.length + (showOverflow ? 1 : 0),
      gap: config.tileSpacing,
      position: position,
    );

    final spotlightRect = layout.spotlight.shift(stageOrigin);
    final tileRects = <String, Rect>{spotlightKey: spotlightRect};
    _stripRects.clear();
    for (var i = 0; i < stripKeys.length && i < layout.strip.length; i++) {
      final r = layout.strip[i].shift(stageOrigin);
      _stripRects[stripKeys[i]] = r;
      tileRects[stripKeys[i]] = r;
    }
    _spotlightRect = spotlightRect;
    _overflowRect = showOverflow && layout.strip.length > stripKeys.length
        ? layout.strip[stripKeys.length].shift(stageOrigin)
        : null;

    // Tiles that disappeared since the last build fade out where they were.
    for (final entry in _lastTileRects.entries) {
      if (!tileRects.containsKey(entry.key) &&
          !_leaving.containsKey(entry.key)) {
        _leaving[entry.key] = entry.value;
        _scheduleLeaveCleanup(entry.key);
      }
    }
    _leaving.removeWhere((k, _) => tileRects.containsKey(k));
    _lastTileRects = tileRects;

    final showLabels = IsmLiveDelegate
        .streamScreenConfigure.resolvedShowParticipantFullNamesInPublisherGrid;
    final animateIn = _built;
    _built = true;

    final radius = BorderRadius.circular(config.tileBorderRadius);
    final children = <Widget>[
      for (final entry in _leaving.entries)
        Positioned.fromRect(
          key: ValueKey<String>('leaving:${entry.key}'),
          rect: entry.value,
          child: IgnorePointer(
            child: _FadeOutBox(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF252C38),
                  borderRadius: radius,
                ),
              ),
            ),
          ),
        ),
      for (final entry in tileRects.entries)
        AnimatedPositioned.fromRect(
          key: ValueKey<String>(entry.key),
          rect: entry.value,
          duration: _tileMove,
          curve: Curves.fastOutSlowIn,
          child: _FadeInScale(
            animate: animateIn,
            child: _tile(
              context,
              byKey[entry.key]!,
              isSpotlight: entry.key == spotlightKey,
              index: indexOf[entry.key] ?? 0,
              showLabels: showLabels,
              labelOnTop: position == IsmLiveSpotlightPosition.top,
              showMore: hostControls &&
                  entry.key != spotlightKey &&
                  _identityOfKey(entry.key) != hostId,
            ),
          ),
        ),
      if (_overflowRect != null)
        AnimatedPositioned.fromRect(
          key: const ValueKey<String>('spotlight-overflow'),
          rect: _overflowRect!,
          duration: _tileMove,
          curve: Curves.fastOutSlowIn,
          child: _FadeInScale(
            animate: animateIn,
            child: _OverflowTile(
              controller: controller,
              config: config,
              tracks: [for (final k in offStage) byKey[k]!],
            ),
          ),
        ),
      if (hostControls ? syncedKey != null : _focusKey != null)
        Positioned(
          top: spotlightRect.top + IsmLiveDimens.eight,
          right:
              constraints.maxWidth - spotlightRect.right + IsmLiveDimens.eight,
          child: _BackToDefaultPill(
            key: _pillKey,
            label: hostControls
                ? IsmLiveStrings.stopSpotlight
                : IsmLiveStrings.backToDefault,
          ),
        ),
    ];

    return Align(
      alignment: Alignment.topCenter,
      child: UnconstrainedBox(
        constrainedAxis: Axis.horizontal,
        clipBehavior: Clip.none,
        child: SizedBox(
          key: _stackKey,
          width: constraints.maxWidth,
          height: layoutViewportHeight,
          child: ColoredBox(
            color: config.backgroundColor,
            child: Stack(children: children),
          ),
        ),
      ),
    );
  }
}

/// One video tile: rounded corners, talking ring, spotlight ring and the
/// name label (HOST badge, mute and talking icons).
class _SpotlightTile extends StatelessWidget {
  const _SpotlightTile({
    required this.participant,
    required this.config,
    required this.isSpotlight,
    required this.showLabel,
    required this.name,
    required this.isHostBadge,
    this.labelOnTop = false,
    this.showMore = false,
    required this.child,
  });

  /// Strip labels move to the top when the spotlight is on top (the bottom of
  /// the strip sits under the chat).
  final bool labelOnTop;

  /// Host only: ⋯ hint on co-host tiles (the whole tile opens the sheet).
  final bool showMore;

  final Participant participant;
  final IsmLivePublisherGridConfig config;
  final bool isSpotlight;
  final bool showLabel;
  final String name;
  final bool isHostBadge;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(config.tileBorderRadius);
    final spotlightBorder = config.hostTileBorder ??
        BorderSide(
          color: _spotlightAccentColor(context),
          width: IsmLiveDimens.two,
        );
    final border = isSpotlight
        ? (config.highlightHost ? spotlightBorder : null)
        : config.tileBorder;

    return AnimatedBuilder(
      animation: participant,
      child: child,
      builder: (context, video) {
        final talking = _isTalking(participant);
        final muted = _isMicMuted(participant);
        return AnimatedContainer(
          duration: _ringFade,
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: config.showTalkingRing && talking
                    ? Colors.white.withValues(alpha: 0.95)
                    : Colors.white.withValues(alpha: 0),
                spreadRadius: IsmLiveDimens.two,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                video!,
                if (border != null && border != BorderSide.none)
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        border: Border.fromBorderSide(border),
                      ),
                    ),
                  ),
                if (showLabel)
                  Positioned(
                    left: IsmLiveDimens.eight,
                    right: showMore
                        ? IsmLiveDimens.eight + IsmLiveDimens.forty
                        : IsmLiveDimens.eight,
                    top: isSpotlight || labelOnTop ? IsmLiveDimens.eight : null,
                    bottom:
                        isSpotlight || labelOnTop ? null : IsmLiveDimens.eight,
                    child: IgnorePointer(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _NameLabel(
                          name: name,
                          isHost: isHostBadge,
                          muted: muted,
                          talking: talking,
                        ),
                      ),
                    ),
                  ),
                if (showMore)
                  Positioned(
                    top: IsmLiveDimens.six,
                    right: IsmLiveDimens.six,
                    child: IgnorePointer(
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          IsmLiveCoHostSheetStyle.of(context).moreIcon,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NameLabel extends StatelessWidget {
  const _NameLabel({
    required this.name,
    required this.isHost,
    required this.muted,
    required this.talking,
  });

  final String name;
  final bool isHost;
  final bool muted;
  final bool talking;

  @override
  Widget build(BuildContext context) {
    final height = IsmLiveDimens.twentyTwo;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isHost) ...[
          Container(
            height: height,
            padding: EdgeInsets.symmetric(horizontal: IsmLiveDimens.six),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _spotlightAccentColor(context),
              borderRadius: BorderRadius.circular(IsmLiveDimens.four),
            ),
            child: Text(
              IsmLiveStrings.coHostBadge,
              style: TextStyle(
                color: Colors.white,
                fontSize: IsmLiveDimens.ten,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ),
          SizedBox(width: IsmLiveDimens.four),
        ],
        Flexible(
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(horizontal: IsmLiveDimens.eight),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(IsmLiveDimens.six),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (muted) ...[
                  IsmLiveImage.svg(
                    IsmLiveAssetConstants.micro_phone_off,
                    color: Colors.white,
                    width: IsmLiveDimens.twelve,
                    height: IsmLiveDimens.twelve,
                  ),
                  SizedBox(width: IsmLiveDimens.four),
                ] else if (talking) ...[
                  Icon(
                    Icons.graphic_eq,
                    color: Colors.white,
                    size: IsmLiveDimens.twelve,
                  ),
                  SizedBox(width: IsmLiveDimens.four),
                ],
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: IsmLiveDimens.twelve,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "+N" tile: co-hosts who are live on audio without a video tile.
class _OverflowTile extends StatelessWidget {
  const _OverflowTile({
    required this.controller,
    required this.config,
    required this.tracks,
  });

  final IsmLiveStreamController controller;
  final IsmLivePublisherGridConfig config;
  final List<IsmLiveParticipantTrack> tracks;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(config.tileBorderRadius);
    return AnimatedBuilder(
      animation: Listenable.merge([for (final t in tracks) t.participant]),
      builder: (context, _) {
        IsmLiveParticipantTrack? talker;
        for (final t in tracks) {
          if (_isTalking(t.participant)) {
            talker = t;
            break;
          }
        }
        final ordered = [
          if (talker != null) talker,
          for (final t in tracks)
            if (!identical(t, talker)) t,
        ];
        final avatars = ordered.take(3).toList();
        final avatarSize = IsmLiveDimens.thirty;
        final overlap = IsmLiveDimens.six;
        final sub = talker == null
            ? IsmLiveStrings.moreOnAudio
            : ParticipantWidget.resolvedDisplayNameForParticipant(
                talker.participant,
              );

        return AnimatedContainer(
          duration: _ringFade,
          decoration: BoxDecoration(
            color: const Color(0xFF2A3240),
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: config.showTalkingRing && talker != null
                    ? Colors.white.withValues(alpha: 0.95)
                    : Colors.white.withValues(alpha: 0),
                spreadRadius: IsmLiveDimens.two,
              ),
            ],
          ),
          child: Semantics(
            button: true,
            label: '${tracks.length} ${IsmLiveStrings.moreOnAudio}',
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: IsmLiveDimens.edgeInsets6,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: avatarSize,
                      width: avatarSize +
                          (avatars.length - 1) * (avatarSize - overlap),
                      child: Stack(
                        children: [
                          for (var i = 0; i < avatars.length; i++)
                            Positioned(
                              left: i * (avatarSize - overlap),
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: i == 0 && talker != null
                                        ? Colors.white
                                        : const Color(0xFF2A3240),
                                    width: IsmLiveDimens.two,
                                  ),
                                ),
                                child: IsmLiveImage.network(
                                  _rtmpProfileImageUrl(controller, avatars[i]),
                                  name: ParticipantWidget
                                      .resolvedDisplayNameForParticipant(
                                    avatars[i].participant,
                                  ),
                                  isProfileImage: true,
                                  height: avatarSize - IsmLiveDimens.four,
                                  width: avatarSize - IsmLiveDimens.four,
                                  showError: false,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(height: IsmLiveDimens.six),
                    Text(
                      '+${tracks.length}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: IsmLiveDimens.twenty,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: IsmLiveDimens.four),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (talker != null) ...[
                          Icon(
                            Icons.graphic_eq,
                            color: Colors.white.withValues(alpha: 0.8),
                            size: IsmLiveDimens.twelve,
                          ),
                          SizedBox(width: IsmLiveDimens.four),
                        ],
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: IsmLiveDimens.twelve,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BackToDefaultPill extends StatelessWidget {
  const _BackToDefaultPill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: Container(
          height: IsmLiveDimens.thirtyTwo,
          padding: EdgeInsets.symmetric(horizontal: IsmLiveDimens.twelve),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(IsmLiveDimens.sixteen),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.replay,
                color: Colors.white,
                size: IsmLiveDimens.fourteen,
              ),
              SizedBox(width: IsmLiveDimens.six),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: IsmLiveDimens.twelve,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
}

/// New tiles fade in and grow from 92%.
class _FadeInScale extends StatefulWidget {
  const _FadeInScale({required this.animate, required this.child});

  final bool animate;
  final Widget child;

  @override
  State<_FadeInScale> createState() => _FadeInScaleState();
}

class _FadeInScaleState extends State<_FadeInScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _tileFadeIn,
    value: widget.animate ? 0 : 1,
  );
  late final Animation<double> _curve =
      CurvedAnimation(parent: _c, curve: Curves.easeOut);

  @override
  void initState() {
    super.initState();
    if (widget.animate) unawaited(_c.forward());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _curve,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1).animate(_curve),
          child: widget.child,
        ),
      );
}

/// Placeholder for a tile that just left, fading out in place.
class _FadeOutBox extends StatefulWidget {
  const _FadeOutBox({required this.child});

  final Widget child;

  @override
  State<_FadeOutBox> createState() => _FadeOutBoxState();
}

class _FadeOutBoxState extends State<_FadeOutBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: _tileFadeOut, value: 1);

  @override
  void initState() {
    super.initState();
    unawaited(_c.reverse());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _c, child: widget.child);
}

class _RtmlView extends StatelessWidget {
  const _RtmlView();

  /// Backend publisher cap; UI fits all co-publishers in one row.
  static const int _maxCoPublishers = 5;

  static const double _videoAspectRatio = 16 / 9;

  /// Main stage height cap when stacked with the co-publisher row.
  static const double _mainStageMaxHeightFraction = 0.58;

  /// Vertical bias for stacked layout: 0 = center, negative = slightly above center.
  static const double _stackedLayoutVerticalBias = -0.35;

  Widget _mainVideo(
    BuildContext context,
    IsmLiveStreamController controller,
    IsmLiveParticipantTrack? mainTrack,
  ) {
    if (mainTrack == null) {
      return NoVideoWidget(
        imageUrl: controller.hostDetails?.image ?? '',
        name: controller.hostDetails?.name ?? '',
        showConnectingState: controller.isViewerJoiningStream,
        connectingText: context
                .liveTranslations?.streamTranslations?.connectingToLiveStream ??
            IsmLiveStrings.connectingToLiveStream,
        initials: controller.hostDetails?.profileInitials,
      );
    }

    return ParticipantWidget.widgetFor(
      mainTrack,
      imageUrl: _rtmpProfileImageUrl(controller, mainTrack),
      showStatsLayer: false,
      showFullVideo: true,
    );
  }

  Widget _coPublisherTile(
    IsmLiveStreamController controller,
    IsmLiveParticipantTrack track,
  ) =>
      ClipRRect(
        borderRadius: BorderRadius.circular(IsmLiveDimens.four),
        child: ParticipantWidget.widgetFor(
          track,
          imageUrl: _rtmpProfileImageUrl(controller, track),
          showStatsLayer: false,
          showFullVideo: false,
        ),
      );

  /// Single row of equal-width co-publisher tiles (max [_maxCoPublishers]).
  Widget _coPublisherRow(
    IsmLiveStreamController controller,
    List<IsmLiveParticipantTrack> coPublishers,
  ) {
    final tiles = coPublishers.take(_maxCoPublishers).toList();
    if (tiles.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        IsmLiveDimens.eight,
        IsmLiveDimens.eight,
        IsmLiveDimens.eight,
        IsmLiveDimens.four,
      ),
      child: Row(
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) SizedBox(width: IsmLiveDimens.eight),
            Expanded(
              child: AspectRatio(
                aspectRatio: _videoAspectRatio,
                child: _coPublisherTile(controller, tiles[i]),
              ),
            ),
          ],
        ],
      ),
    );
  }

  double _coPublisherRowHeight(double layoutWidth, int tileCount) {
    if (tileCount <= 0) {
      return 0;
    }
    final horizontalPad = IsmLiveDimens.eight * 2;
    final gaps = IsmLiveDimens.eight * (tileCount - 1);
    final tileWidth = (layoutWidth - horizontalPad - gaps) / tileCount;
    final tileHeight = tileWidth / _videoAspectRatio;
    return tileHeight + IsmLiveDimens.eight + IsmLiveDimens.four;
  }

  double _mainStageHeight(
    double width,
    double maxHeight, {
    required double coPublisherRowHeight,
  }) {
    final aspectHeight = width / _videoAspectRatio;
    final maxMainByViewport = max(
      1.0,
      (maxHeight - coPublisherRowHeight) * _mainStageMaxHeightFraction,
    );
    return min(aspectHeight, maxMainByViewport);
  }

  Widget _rtmpStackedLayout({
    required double width,
    required double mainHeight,
    required Widget mainVideo,
    required IsmLiveStreamController controller,
    required List<IsmLiveParticipantTrack> coPublishers,
  }) =>
      Align(
        alignment: const Alignment(0, _stackedLayoutVerticalBias),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: width,
              height: mainHeight,
              child: mainVideo,
            ),
            _coPublisherRow(controller, coPublishers),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => GetX<IsmLiveStreamController>(
        builder: (controller) {
          final mainTrack = _rtmpMainTrack(controller);
          final coPublishers = mainTrack == null
              ? const <IsmLiveParticipantTrack>[]
              : _rtmpCoPublisherTracks(controller, mainTrack);
          final mainVideo = _mainVideo(context, controller, mainTrack);

          return ColoredBox(
            color: Colors.black,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;

                if (coPublishers.isEmpty) {
                  return Center(
                    child: SizedBox(
                      width: width,
                      height: constraints.maxHeight,
                      child: mainVideo,
                    ),
                  );
                }

                final coCount = min(coPublishers.length, _maxCoPublishers);
                final coRowHeight = _coPublisherRowHeight(width, coCount);
                final mainHeight = _mainStageHeight(
                  width,
                  constraints.maxHeight,
                  coPublisherRowHeight: coRowHeight,
                );

                return _rtmpStackedLayout(
                  width: width,
                  mainHeight: mainHeight,
                  mainVideo: mainVideo,
                  controller: controller,
                  coPublishers: coPublishers,
                );
              },
            ),
          );
        },
      );
}
