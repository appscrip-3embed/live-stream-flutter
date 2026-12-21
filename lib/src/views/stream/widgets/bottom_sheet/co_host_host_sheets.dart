import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart' show Participant;

/// Whether [participant]'s mic is off, read from LiveKit.
bool ismLiveParticipantMicMuted(Participant participant) {
  final pubs = participant.audioTrackPublications;
  if (pubs.isEmpty) return true;
  final pub = pubs.first;
  return pub.track?.muted ?? pub.muted;
}

/// Shared frame: rounded top, drag handle, safe-area bottom padding.
class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final s = IsmLiveCoHostSheetStyle.of(context);
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * s.maxHeightFactor,
      ),
      decoration: BoxDecoration(
        color: s.backgroundColor,
        borderRadius: s.borderRadius,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: s.padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (s.showHandle)
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: EdgeInsets.only(bottom: IsmLiveDimens.twelve),
                    decoration: BoxDecoration(
                      color: s.handleColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle({
    required this.title,
    this.subtitle,
    this.compact = false,
  });

  final String title;
  final String? subtitle;

  /// List-row look (name and status styles) instead of a sheet title.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = IsmLiveCoHostSheetStyle.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: compact ? s.nameStyle : s.titleStyle),
        if (subtitle != null) ...[
          SizedBox(height: IsmLiveDimens.two),
          Text(
            subtitle!,
            style: compact ? s.statusStyle : s.subtitleStyle,
          ),
        ],
      ],
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.label,
    required this.onTap,
    this.filledColor,
  });

  final String label;
  final VoidCallback onTap;
  final Color? filledColor;

  @override
  Widget build(BuildContext context) {
    final s = IsmLiveCoHostSheetStyle.of(context);
    final filled = filledColor != null;
    final shape = RoundedRectangleBorder(borderRadius: s.buttonBorderRadius);
    return SizedBox(
      height: s.buttonHeight,
      child: filled
          ? ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: filledColor,
                foregroundColor: s.primaryButtonForegroundColor,
                elevation: 0,
                shape: shape,
              ),
              child: Text(
                label,
                style: s.buttonTextStyle
                    .copyWith(color: s.primaryButtonForegroundColor),
              ),
            )
          : OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: s.secondaryButtonForegroundColor,
                side: BorderSide(color: s.secondaryButtonBorderColor),
                shape: shape,
              ),
              child: Text(
                label,
                style: s.buttonTextStyle
                    .copyWith(color: s.secondaryButtonForegroundColor),
              ),
            ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.color,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? color;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final s = IsmLiveCoHostSheetStyle.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: EdgeInsets.symmetric(
          horizontal: IsmLiveDimens.four,
          vertical: IsmLiveDimens.eight,
        ),
        decoration: BoxDecoration(
          border: showDivider
              ? Border(bottom: BorderSide(color: s.dividerColor))
              : null,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color ?? s.iconColor),
            SizedBox(width: IsmLiveDimens.twelve),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: color == null
                        ? s.actionTitleStyle
                        : s.actionTitleStyle.copyWith(color: color),
                  ),
                  Text(subtitle, style: s.actionSubtitleStyle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Host sheet for one co-host: Spotlight for everyone, Mute mic / Ask to
/// unmute, and Remove from live (with a confirm step). Opened by tapping a
/// co-host tile, its ⋯ button, or ⋯ in "Everyone on this live".
class IsmLiveCoHostManageSheet extends StatefulWidget {
  const IsmLiveCoHostManageSheet({
    super.key,
    required this.participant,
    required this.name,
    this.imageUrl,
    required this.onScreen,
    required this.isSpotlighted,
    required this.onToggleSpotlight,
    required this.onMute,
    required this.onAskToUnmute,
    required this.onRemove,
  });

  final Participant participant;
  final String name;
  final String? imageUrl;

  /// Has a video tile, as opposed to being live on audio only.
  final bool onScreen;

  /// Currently in the big tile for everyone.
  final bool isSpotlighted;

  final VoidCallback onToggleSpotlight;
  final VoidCallback onMute;
  final VoidCallback onAskToUnmute;
  final VoidCallback onRemove;

  @override
  State<IsmLiveCoHostManageSheet> createState() =>
      _IsmLiveCoHostManageSheetState();
}

class _IsmLiveCoHostManageSheetState extends State<IsmLiveCoHostManageSheet> {
  bool _confirm = false;

  void _run(VoidCallback action) {
    Navigator.of(context).pop();
    action();
  }

  @override
  Widget build(BuildContext context) {
    final s = IsmLiveCoHostSheetStyle.of(context);
    return AnimatedBuilder(
      animation: widget.participant,
      builder: (context, _) {
        final micMuted = ismLiveParticipantMicMuted(widget.participant);
        final camOn = widget.participant.isCameraEnabled();
        final status = [
          IsmLiveStrings.coHost,
          if (!widget.onScreen) IsmLiveStrings.onAudio,
          micMuted ? IsmLiveStrings.muted : IsmLiveStrings.micOn,
          camOn ? IsmLiveStrings.cameraOn : IsmLiveStrings.cameraOff,
        ].join(' · ');

        final header = Row(
          children: [
            IsmLiveImage.network(
              widget.imageUrl ?? '',
              name: widget.name,
              isProfileImage: true,
              height: s.avatarSize,
              width: s.avatarSize,
              showError: false,
            ),
            SizedBox(width: IsmLiveDimens.twelve),
            Expanded(child: _SheetTitle(title: widget.name, subtitle: status)),
          ],
        );

        if (_confirm) {
          return _SheetFrame(
            children: [
              header,
              SizedBox(height: IsmLiveDimens.sixteen),
              Text(
                IsmLiveStrings.removeFromLiveConfirm(widget.name),
                style: s.titleStyle,
              ),
              SizedBox(height: IsmLiveDimens.six),
              Text(
                IsmLiveStrings.removeFromLiveBody,
                style: s.subtitleStyle,
              ),
              SizedBox(height: IsmLiveDimens.sixteen),
              Row(
                children: [
                  Expanded(
                    child: _SheetButton(
                      label: IsmLiveStrings.cancel,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ),
                  SizedBox(width: IsmLiveDimens.twelve),
                  Expanded(
                    child: _SheetButton(
                      label: IsmLiveStrings.remove,
                      filledColor: s.dangerColor,
                      onTap: () => _run(widget.onRemove),
                    ),
                  ),
                ],
              ),
            ],
          );
        }

        return _SheetFrame(
          children: [
            header,
            SizedBox(height: IsmLiveDimens.twelve),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: s.dividerColor)),
              ),
              child: Column(
                children: [
                  _ActionRow(
                    icon: s.spotlightIcon,
                    title: widget.isSpotlighted
                        ? IsmLiveStrings.stopSpotlight
                        : IsmLiveStrings.spotlightForEveryone,
                    subtitle: widget.isSpotlighted
                        ? IsmLiveStrings.stopSpotlightSub
                        : (widget.onScreen
                            ? IsmLiveStrings.spotlightForEveryoneSub
                            : IsmLiveStrings.spotlightFromAudioSub),
                    onTap: () => _run(widget.onToggleSpotlight),
                  ),
                  _ActionRow(
                    icon: micMuted ? s.askToUnmuteIcon : s.muteIcon,
                    title: micMuted
                        ? IsmLiveStrings.askToUnmute
                        : IsmLiveStrings.muteMic,
                    subtitle: micMuted
                        ? IsmLiveStrings.askToUnmuteSub
                        : IsmLiveStrings.muteMicSub,
                    onTap: () =>
                        _run(micMuted ? widget.onAskToUnmute : widget.onMute),
                  ),
                  _ActionRow(
                    icon: s.removeIcon,
                    title: IsmLiveStrings.removeFromLive,
                    subtitle: IsmLiveStrings.removeFromLiveSub,
                    color: s.dangerColor,
                    showDivider: false,
                    onTap: () => setState(() => _confirm = true),
                  ),
                ],
              ),
            ),
            SizedBox(height: IsmLiveDimens.twelve),
            _SheetButton(
              label: IsmLiveStrings.cancel,
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }
}

/// One on-screen co-host the host can move to audio in
/// [IsmLiveCoHostSwapSheet].
class IsmLiveCoHostSwapOption {
  const IsmLiveCoHostSwapOption({
    required this.participant,
    required this.name,
    this.imageUrl,
    required this.onMoveToAudio,
  });

  final Participant participant;
  final String name;
  final String? imageUrl;
  final VoidCallback onMoveToAudio;
}

/// "Show X on screen: who should move to audio?" The swap changes only the
/// host's own screen.
class IsmLiveCoHostSwapSheet extends StatelessWidget {
  const IsmLiveCoHostSwapSheet({
    super.key,
    required this.name,
    required this.options,
    this.onBack,
  });

  /// Who is being brought on screen.
  final String name;

  /// On-screen co-hosts (never the spotlighted one).
  final List<IsmLiveCoHostSwapOption> options;

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final s = IsmLiveCoHostSheetStyle.of(context);
    return _SheetFrame(
      children: [
        _SheetTitle(
          title: IsmLiveStrings.showOnScreen(name),
          subtitle: IsmLiveStrings.whoMovesToAudio,
        ),
        SizedBox(height: IsmLiveDimens.twelve),
        Flexible(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: s.dividerColor)),
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final o in options)
                  AnimatedBuilder(
                    animation: o.participant,
                    builder: (context, _) {
                      final muted = ismLiveParticipantMicMuted(o.participant);
                      final status = [
                        muted ? IsmLiveStrings.muted : IsmLiveStrings.micOn,
                        if (!o.participant.isCameraEnabled())
                          IsmLiveStrings.cameraOff,
                        if (o.participant.isSpeaking && !muted)
                          IsmLiveStrings.talkingNow,
                      ].join(' · ');
                      return InkWell(
                        onTap: () {
                          Navigator.of(context).pop();
                          o.onMoveToAudio();
                        },
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 56),
                          padding: EdgeInsets.symmetric(
                            horizontal: IsmLiveDimens.four,
                            vertical: IsmLiveDimens.eight,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: s.dividerColor),
                            ),
                          ),
                          child: Row(
                            children: [
                              IsmLiveImage.network(
                                o.imageUrl ?? '',
                                name: o.name,
                                isProfileImage: true,
                                height: s.avatarSize,
                                width: s.avatarSize,
                                showError: false,
                              ),
                              SizedBox(width: IsmLiveDimens.twelve),
                              Expanded(
                                child: _SheetTitle(
                                  title: o.name,
                                  subtitle: status,
                                  compact: true,
                                ),
                              ),
                              Text(
                                IsmLiveStrings.moveToAudio,
                                style: s.buttonTextStyle.copyWith(
                                  color: s.accentColor,
                                  fontSize: s.buttonTextStyle.fontSize ?? 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
        SizedBox(height: IsmLiveDimens.twelve),
        _SheetButton(
          label: IsmLiveStrings.back,
          onTap: () {
            Navigator.of(context).pop();
            onBack?.call();
          },
        ),
      ],
    );
  }
}

/// Host's Layout sheet: spotlight at the bottom (default) or on top, for
/// everyone watching.
class IsmLiveStageLayoutSheet extends StatelessWidget {
  const IsmLiveStageLayoutSheet({
    super.key,
    required this.current,
    required this.stripCount,
    required this.onSelected,
  });

  final IsmLiveSpotlightPosition current;

  /// Strip slots on stage now (co-host tiles plus "+N"), for the diagrams.
  final int stripCount;

  final ValueChanged<IsmLiveSpotlightPosition> onSelected;

  @override
  Widget build(BuildContext context) => _SheetFrame(
        children: [
          _SheetTitle(
            title: IsmLiveStrings.stageLayout,
            subtitle: IsmLiveStrings.stageLayoutSubtitle,
          ),
          SizedBox(height: IsmLiveDimens.fourteen),
          Row(
            children: [
              Expanded(
                child: _LayoutOption(
                  position: IsmLiveSpotlightPosition.bottom,
                  selected: current == IsmLiveSpotlightPosition.bottom,
                  stripCount: stripCount,
                  label: IsmLiveStrings.spotlightAtBottom,
                  sub: IsmLiveStrings.spotlightAtBottomSub,
                  onTap: () {
                    Navigator.of(context).pop();
                    onSelected(IsmLiveSpotlightPosition.bottom);
                  },
                ),
              ),
              SizedBox(width: IsmLiveDimens.twelve),
              Expanded(
                child: _LayoutOption(
                  position: IsmLiveSpotlightPosition.top,
                  selected: current == IsmLiveSpotlightPosition.top,
                  stripCount: stripCount,
                  label: IsmLiveStrings.spotlightOnTop,
                  sub: IsmLiveStrings.spotlightOnTopSub,
                  onTap: () {
                    Navigator.of(context).pop();
                    onSelected(IsmLiveSpotlightPosition.top);
                  },
                ),
              ),
            ],
          ),
          SizedBox(height: IsmLiveDimens.fourteen),
          _SheetButton(
            label: IsmLiveStrings.done,
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      );
}

class _LayoutOption extends StatelessWidget {
  const _LayoutOption({
    required this.position,
    required this.selected,
    required this.stripCount,
    required this.label,
    required this.sub,
    required this.onTap,
  });

  final IsmLiveSpotlightPosition position;
  final bool selected;
  final int stripCount;
  final String label;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = IsmLiveCoHostSheetStyle.of(context);
    final selectedColor = s.layoutOptionSelectedColor;
    // Stage is 374×602 on the design phone; diagrams are drawn at 0.2 scale.
    const stage = Size(374, 602);
    const scale = 0.2;
    final layout = IsmLiveSpotlightLayout.compute(
      stage: stage,
      stripCount: stripCount.clamp(1, IsmLiveSpotlightLayout.maxStripSlots),
      gap: 4,
      position: position,
    );
    Widget box(Rect r, {required bool main}) => Positioned(
          left: r.left * scale,
          top: r.top * scale,
          width: r.width * scale - 1,
          height: r.height * scale - 1,
          child: Container(
            decoration: BoxDecoration(
              color: main
                  ? s.layoutDiagramSpotlightColor
                  : s.layoutDiagramStripColor,
              borderRadius: BorderRadius.circular(2),
              border:
                  main ? Border.all(color: selectedColor, width: 1.5) : null,
            ),
          ),
        );

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: s.layoutOptionBorderRadius,
        child: Container(
          padding: EdgeInsets.fromLTRB(
            IsmLiveDimens.ten,
            IsmLiveDimens.fourteen,
            IsmLiveDimens.ten,
            IsmLiveDimens.twelve,
          ),
          decoration: BoxDecoration(
            color: selected ? s.layoutOptionSelectedBackgroundColor : null,
            borderRadius: s.layoutOptionBorderRadius,
            border: Border.all(
              color: selected ? selectedColor : s.layoutOptionBorderColor,
              width: 2,
            ),
          ),
          child: Stack(
            children: [
              Column(
                children: [
                  Container(
                    width: stage.width * scale,
                    height: stage.height * scale,
                    decoration: BoxDecoration(
                      color: s.layoutDiagramBackgroundColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Stack(
                      children: [
                        box(layout.spotlight, main: true),
                        for (final r in layout.strip) box(r, main: false),
                      ],
                    ),
                  ),
                  SizedBox(height: IsmLiveDimens.ten),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: s.layoutOptionTitleStyle,
                  ),
                  SizedBox(height: IsmLiveDimens.two),
                  Text(
                    sub,
                    textAlign: TextAlign.center,
                    style: s.layoutOptionSubtitleStyle,
                  ),
                ],
              ),
              if (selected)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: selectedColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: s.primaryButtonForegroundColor,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown to a co-host when the host asks them to unmute. Their mic is only
/// turned on if they tap Unmute.
class IsmLiveUnmuteRequestSheet extends StatelessWidget {
  const IsmLiveUnmuteRequestSheet({super.key, required this.onUnmute});

  final VoidCallback onUnmute;

  @override
  Widget build(BuildContext context) {
    final s = IsmLiveCoHostSheetStyle.of(context);
    return _SheetFrame(
      children: [
        Row(
          children: [
            Icon(s.unmuteRequestIcon, color: s.accentColor),
            SizedBox(width: IsmLiveDimens.twelve),
            Expanded(
              child: _SheetTitle(title: IsmLiveStrings.hostAskedToUnmute),
            ),
          ],
        ),
        SizedBox(height: IsmLiveDimens.sixteen),
        Row(
          children: [
            Expanded(
              child: _SheetButton(
                label: IsmLiveStrings.notNow,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
            SizedBox(width: IsmLiveDimens.twelve),
            Expanded(
              child: _SheetButton(
                label: IsmLiveStrings.unmute,
                filledColor: s.accentColor,
                onTap: () {
                  Navigator.of(context).pop();
                  onUnmute();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
