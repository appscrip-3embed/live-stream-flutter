import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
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
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final bgColor = context.liveTheme?.backgroundColor ??
        (isDarkMode ? const Color(0xFF121212) : Colors.white);
    final textColor = isDarkMode ? Colors.white : Colors.black;
    final subtitleColor = context.liveTheme?.unselectedTextColor ??
        (isDarkMode ? const Color(0xFFB0B0B0) : Colors.grey);

    Widget header(String text) => Padding(
          padding: EdgeInsets.fromLTRB(
            IsmLiveDimens.sixteen,
            IsmLiveDimens.sixteen,
            IsmLiveDimens.sixteen,
            IsmLiveDimens.eight,
          ),
          child: Text(
            text,
            style: TextStyle(
              color: subtitleColor,
              fontSize: IsmLiveDimens.twelve,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
            ),
          ),
        );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.8,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(
            IsmLiveDelegate.bottomSheetBorderRadius?.topLeft.x ??
                IsmLiveDimens.thirty,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                IsmLiveDimens.sixteen,
                IsmLiveDimens.sixteen,
                IsmLiveDimens.eight,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      IsmLiveStrings.everyoneOnThisLive,
                      style: TextStyle(
                        color: textColor,
                        fontSize: IsmLiveDimens.sixteen,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: Get.back,
                    child: Text(IsmLiveStrings.done),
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
                    _PersonRow(
                      entry: e,
                      textColor: textColor,
                      subtitleColor: subtitleColor,
                    ),
                  if (onAudio.isNotEmpty) ...[
                    header('${IsmLiveStrings.onAudio} · ${onAudio.length}'),
                    for (final e in onAudio)
                      _PersonRow(
                        entry: e,
                        textColor: textColor,
                        subtitleColor: subtitleColor,
                      ),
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
  const _PersonRow({
    required this.entry,
    required this.textColor,
    required this.subtitleColor,
  });

  final IsmLiveCoHostPeopleEntry entry;
  final Color textColor;
  final Color subtitleColor;

  bool get _micMuted {
    final pubs = entry.participant.audioTrackPublications;
    if (pubs.isEmpty) return true;
    final pub = pubs.first;
    return pub.track?.muted ?? pub.muted;
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.liveTheme?.primaryColor ?? const Color(0xFF006CD8);
    return AnimatedBuilder(
      animation: entry.participant,
      builder: (context, _) {
        final muted = _micMuted;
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
                  height: IsmLiveDimens.forty,
                  width: IsmLiveDimens.forty,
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
                            style: TextStyle(
                              color: textColor,
                              fontSize: IsmLiveDimens.fourteen,
                              fontWeight: FontWeight.w600,
                            ),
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
                              color: accent,
                              borderRadius:
                                  BorderRadius.circular(IsmLiveDimens.four),
                            ),
                            child: Text(
                              IsmLiveStrings.coHostBadge,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: IsmLiveDimens.ten,
                                fontWeight: FontWeight.w700,
                              ),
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
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: IsmLiveDimens.twelve,
                      ),
                    ),
                  ],
                ),
              ),
              if (entry.isWatching)
                Text(
                  IsmLiveStrings.watching,
                  style: TextStyle(
                    color: accent,
                    fontSize: IsmLiveDimens.twelve,
                    fontWeight: FontWeight.w600,
                  ),
                )
              else if (entry.onWatch != null)
                OutlinedButton(
                  onPressed: () {
                    Get.back<void>();
                    entry.onWatch!();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accent,
                    side: BorderSide(color: accent),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(IsmLiveStrings.watch),
                ),
            ],
          ),
        );
      },
    );
  }
}
