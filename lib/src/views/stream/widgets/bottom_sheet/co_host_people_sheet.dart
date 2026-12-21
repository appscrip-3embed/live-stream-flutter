import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart' show Participant;

/// One row of [IsmLiveCoHostPeopleSheet].
class IsmLiveCoHostPeopleEntry {
  const IsmLiveCoHostPeopleEntry({
    required this.participant,
    required this.name,
    this.imageUrl,
    this.isHost = false,
    this.isScreenShare = false,
    this.onScreen = false,
    this.isWatching = false,
    this.onWatch,
    this.onShow,
    this.onManage,
  });

  final Participant participant;
  final String name;
  final String? imageUrl;
  final bool isHost;
  final bool isScreenShare;

  /// Has a video tile on this device.
  final bool onScreen;

  /// In the spotlight on this device because the user picked them.
  final bool isWatching;

  /// Puts this person in the spotlight on this device. `null` hides the
  /// Watch button (e.g. for whoever already holds the spotlight by default).
  final VoidCallback? onWatch;

  /// Host only: brings this co-host (live on audio) onto the host's screen.
  /// `null` hides the Show button.
  final VoidCallback? onShow;

  /// Host only: opens the manage sheet (spotlight, mute, remove). `null`
  /// hides the ⋯ button.
  final VoidCallback? onManage;
}

/// "Everyone on this live": who has a video tile and who is live on audio
/// only, opened from the "+N" tile of the spotlight co-host grid.
class IsmLiveCoHostPeopleSheet extends StatelessWidget {
  const IsmLiveCoHostPeopleSheet({
    super.key,
    required this.onScreen,
    required this.onAudio,
  });

  final List<IsmLiveCoHostPeopleEntry> onScreen;
  final List<IsmLiveCoHostPeopleEntry> onAudio;

  @override
  Widget build(BuildContext context) {
    final s = IsmLiveCoHostSheetStyle.of(context);

    Widget header(String text) => Padding(
          padding: EdgeInsets.fromLTRB(
            IsmLiveDimens.sixteen,
            IsmLiveDimens.sixteen,
            IsmLiveDimens.sixteen,
            IsmLiveDimens.eight,
          ),
          child: Text(text, style: s.sectionHeaderStyle),
        );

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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s.showHandle)
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: EdgeInsets.only(top: IsmLiveDimens.eight),
                  decoration: BoxDecoration(
                    color: s.handleColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                IsmLiveDimens.sixteen,
                s.showHandle ? IsmLiveDimens.eight : IsmLiveDimens.sixteen,
                IsmLiveDimens.eight,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      IsmLiveStrings.everyoneOnThisLive,
                      style: s.titleStyle,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      IsmLiveStrings.done,
                      style:
                          s.buttonTextStyle.copyWith(color: s.accentColor),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.only(bottom: IsmLiveDimens.sixteen),
                children: [
                  header('${IsmLiveStrings.onScreen} · ${onScreen.length}'),
                  for (final e in onScreen)
                    _PersonRow(entry: e, style: s),
                  if (onAudio.isNotEmpty) ...[
                    header('${IsmLiveStrings.onAudio} · ${onAudio.length}'),
                    for (final e in onAudio)
                      _PersonRow(entry: e, style: s),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({required this.entry, required this.style});

  final IsmLiveCoHostPeopleEntry entry;
  final IsmLiveCoHostSheetStyle style;

  @override
  Widget build(BuildContext context) {
    final s = style;
    final accent = s.accentColor;
    final actionStyle = s.buttonTextStyle.copyWith(color: accent);
    return AnimatedBuilder(
      animation: entry.participant,
      builder: (context, _) {
        final muted = ismLiveParticipantMicMuted(entry.participant);
        final talking = entry.participant.isSpeaking && !muted;
        final status = [
          muted ? IsmLiveStrings.muted : IsmLiveStrings.micOn,
          if (!entry.isScreenShare &&
              !entry.participant.isCameraEnabled() &&
              entry.onScreen)
            IsmLiveStrings.cameraOff,
        ].join(' · ');

        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: IsmLiveDimens.sixteen,
            vertical: IsmLiveDimens.eight,
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(IsmLiveDimens.two),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: talking ? accent : Colors.transparent,
                    width: IsmLiveDimens.two,
                  ),
                ),
                child: IsmLiveImage.network(
                  entry.imageUrl ?? '',
                  name: entry.name,
                  isProfileImage: true,
                  height: s.avatarSize,
                  width: s.avatarSize,
                  showError: false,
                ),
              ),
              SizedBox(width: IsmLiveDimens.twelve),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            entry.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: s.nameStyle,
                          ),
                        ),
                        if (entry.isHost && !entry.isScreenShare) ...[
                          SizedBox(width: IsmLiveDimens.six),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: IsmLiveDimens.six,
                              vertical: IsmLiveDimens.two,
                            ),
                            decoration: BoxDecoration(
                              color: s.hostBadgeColor,
                              borderRadius:
                                  BorderRadius.circular(IsmLiveDimens.four),
                            ),
                            child: Text(
                              IsmLiveStrings.coHostBadge,
                              style: s.hostBadgeTextStyle,
                            ),
                          ),
                        ],
                        if (talking) ...[
                          SizedBox(width: IsmLiveDimens.six),
                          Icon(
                            Icons.graphic_eq,
                            size: IsmLiveDimens.fourteen,
                            color: accent,
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: IsmLiveDimens.two),
                    Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: s.statusStyle,
                    ),
                  ],
                ),
              ),
              if (entry.onShow != null)
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    entry.onShow!();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accent,
                    side: BorderSide(color: accent),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(IsmLiveStrings.show, style: actionStyle),
                )
              else if (entry.isWatching)
                Text(
                  IsmLiveStrings.watching,
                  style: actionStyle.copyWith(
                    fontSize: s.buttonTextStyle.fontSize ?? IsmLiveDimens.twelve,
                  ),
                )
              else if (entry.onWatch != null)
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    entry.onWatch!();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accent,
                    side: BorderSide(color: accent),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(IsmLiveStrings.watch, style: actionStyle),
                ),
              if (entry.onManage != null)
                IconButton(
                  tooltip: entry.name,
                  onPressed: () {
                    Navigator.of(context).pop();
                    entry.onManage!();
                  },
                  icon: Icon(s.moreIcon, color: s.iconColor),
                ),
            ],
          ),
        );
      },
    );
  }
}
