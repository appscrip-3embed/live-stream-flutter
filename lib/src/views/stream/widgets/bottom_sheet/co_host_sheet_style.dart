import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter/material.dart';

/// [IsmLiveCoHostSheetTheme] with every value filled in: the app's theme
/// first, then the live theme, then the design defaults (light or dark).
/// Use [IsmLiveCoHostSheetStyle.of] to match the SDK sheets in your own UI.
class IsmLiveCoHostSheetStyle {
  IsmLiveCoHostSheetStyle._({
    required this.backgroundColor,
    required this.borderRadius,
    required this.padding,
    required this.maxHeightFactor,
    required this.showHandle,
    required this.handleColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.dividerColor,
    required this.accentColor,
    required this.dangerColor,
    required this.iconColor,
    required this.titleStyle,
    required this.subtitleStyle,
    required this.actionTitleStyle,
    required this.actionSubtitleStyle,
    required this.sectionHeaderStyle,
    required this.nameStyle,
    required this.statusStyle,
    required this.buttonTextStyle,
    required this.buttonHeight,
    required this.buttonBorderRadius,
    required this.primaryButtonForegroundColor,
    required this.secondaryButtonForegroundColor,
    required this.secondaryButtonBorderColor,
    required this.avatarSize,
    required this.hostBadgeColor,
    required this.hostBadgeTextStyle,
    required this.spotlightIcon,
    required this.muteIcon,
    required this.askToUnmuteIcon,
    required this.removeIcon,
    required this.unmuteRequestIcon,
    required this.moreIcon,
    required this.layoutOptionBorderColor,
    required this.layoutOptionSelectedColor,
    required this.layoutOptionSelectedBackgroundColor,
    required this.layoutOptionBorderRadius,
    required this.layoutDiagramBackgroundColor,
    required this.layoutDiagramSpotlightColor,
    required this.layoutDiagramStripColor,
    required this.layoutOptionTitleStyle,
    required this.layoutOptionSubtitleStyle,
    required this.layoutButtonBackgroundColor,
    required this.layoutButtonForegroundColor,
    required this.layoutButtonTextStyle,
    required this.layoutButtonIcon,
    required this.layoutButtonBorderRadius,
  });

  /// Resolves [theme] (default: the configured
  /// [IsmLivePublisherGridConfig.sheetTheme]) for [context].
  factory IsmLiveCoHostSheetStyle.of(
    BuildContext context, {
    IsmLiveCoHostSheetTheme? theme,
  }) {
    final t = theme ??
        IsmLiveDelegate.streamScreenConfigure.publisherGridConfig?.sheetTheme ??
        const IsmLiveCoHostSheetTheme();
    final live = context.liveTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final font = t.fontFamily ?? live?.fontFamily;

    final title = t.titleColor ?? (dark ? Colors.white : _navy);
    final subtitle = t.subtitleColor ??
        live?.unselectedTextColor ??
        (dark ? const Color(0xFFB0B0B0) : const Color(0xFF6B7280));
    final accent = t.accentColor ?? live?.primaryColor ?? _designBlue;
    final selected = t.layoutOptionSelectedColor ?? accent;

    TextStyle base(Color color, double size, [FontWeight? weight]) =>
        TextStyle(
          fontFamily: font,
          color: color,
          fontSize: size,
          fontWeight: weight,
        );

    return IsmLiveCoHostSheetStyle._(
      backgroundColor: t.backgroundColor ??
          live?.backgroundColor ??
          (dark ? const Color(0xFF121212) : Colors.white),
      borderRadius: t.borderRadius ??
          BorderRadius.vertical(
            top: Radius.circular(
              IsmLiveDelegate.bottomSheetBorderRadius?.topLeft.x ??
                  IsmLiveDimens.sixteen,
            ),
          ),
      padding: t.padding ??
          EdgeInsets.fromLTRB(
            IsmLiveDimens.sixteen,
            IsmLiveDimens.eight,
            IsmLiveDimens.sixteen,
            IsmLiveDimens.sixteen,
          ),
      maxHeightFactor: t.maxHeightFactor ?? 0.85,
      showHandle: t.showHandle ?? true,
      handleColor: t.handleColor ?? _lightBorder,
      titleColor: title,
      subtitleColor: subtitle,
      dividerColor: t.dividerColor ??
          (dark ? const Color(0xFF2A2A2A) : const Color(0xFFE4E8EF)),
      accentColor: accent,
      dangerColor: t.dangerColor ?? _dangerRed,
      iconColor: t.iconColor ?? title,
      titleStyle: base(title, IsmLiveDimens.sixteen, FontWeight.w600)
          .merge(t.titleStyle),
      subtitleStyle: base(subtitle, 13).merge(t.subtitleStyle),
      actionTitleStyle: base(title, IsmLiveDimens.fourteen, FontWeight.w600)
          .merge(t.actionTitleStyle),
      actionSubtitleStyle: base(subtitle, 13).merge(t.actionSubtitleStyle),
      sectionHeaderStyle:
          base(subtitle, IsmLiveDimens.twelve, FontWeight.w600)
              .copyWith(letterSpacing: 0.4)
              .merge(t.sectionHeaderStyle),
      nameStyle: base(title, IsmLiveDimens.fourteen, FontWeight.w600)
          .merge(t.nameStyle),
      statusStyle: base(subtitle, IsmLiveDimens.twelve).merge(t.statusStyle),
      buttonTextStyle: TextStyle(fontFamily: font, fontWeight: FontWeight.w600)
          .merge(t.buttonTextStyle),
      buttonHeight: t.buttonHeight ?? 48,
      buttonBorderRadius:
          t.buttonBorderRadius ?? BorderRadius.circular(IsmLiveDimens.eight),
      primaryButtonForegroundColor:
          t.primaryButtonForegroundColor ?? Colors.white,
      secondaryButtonForegroundColor: t.secondaryButtonForegroundColor ?? title,
      secondaryButtonBorderColor: t.secondaryButtonBorderColor ?? _lightBorder,
      avatarSize: t.avatarSize ?? IsmLiveDimens.forty,
      hostBadgeColor: t.hostBadgeColor ?? accent,
      hostBadgeTextStyle:
          base(Colors.white, IsmLiveDimens.ten, FontWeight.w700)
              .merge(t.hostBadgeTextStyle),
      spotlightIcon: t.spotlightIcon ?? Icons.open_in_full_rounded,
      muteIcon: t.muteIcon ?? Icons.mic_off,
      askToUnmuteIcon: t.askToUnmuteIcon ?? Icons.mic_none_rounded,
      removeIcon: t.removeIcon ?? Icons.person_remove_outlined,
      unmuteRequestIcon: t.unmuteRequestIcon ??
          t.askToUnmuteIcon ??
          Icons.mic_none_rounded,
      moreIcon: t.moreIcon ?? Icons.more_horiz,
      layoutOptionBorderColor: t.layoutOptionBorderColor ?? _lightBorder,
      layoutOptionSelectedColor: selected,
      layoutOptionSelectedBackgroundColor:
          t.layoutOptionSelectedBackgroundColor ??
              selected.withValues(alpha: 0.06),
      layoutOptionBorderRadius: t.layoutOptionBorderRadius ??
          BorderRadius.circular(IsmLiveDimens.twelve),
      layoutDiagramBackgroundColor:
          t.layoutDiagramBackgroundColor ?? const Color(0xFFF6F6F6),
      layoutDiagramSpotlightColor:
          t.layoutDiagramSpotlightColor ?? const Color(0xFFCFE2F8),
      layoutDiagramStripColor:
          t.layoutDiagramStripColor ?? const Color(0xFFE4E8EF),
      layoutOptionTitleStyle:
          base(title, IsmLiveDimens.fourteen, FontWeight.w600)
              .merge(t.layoutOptionTitleStyle),
      layoutOptionSubtitleStyle:
          base(subtitle, 12).merge(t.layoutOptionSubtitleStyle),
      layoutButtonBackgroundColor:
          t.layoutButtonBackgroundColor ?? Colors.black12,
      layoutButtonForegroundColor:
          t.layoutButtonForegroundColor ?? IsmLiveColors.white,
      layoutButtonTextStyle: IsmLiveStyles.white12
          .copyWith(
            fontFamily: font,
            color: t.layoutButtonForegroundColor ?? IsmLiveColors.white,
          )
          .merge(t.layoutButtonTextStyle),
      layoutButtonIcon: t.layoutButtonIcon ?? Icons.dashboard_outlined,
      layoutButtonBorderRadius: t.layoutButtonBorderRadius ??
          BorderRadius.circular(IsmLiveDimens.eight),
    );
  }

  static const _navy = Color(0xFF001E57);
  static const _designBlue = Color(0xFF006CD8);
  static const _dangerRed = Color(0xFFC62828);
  static const _lightBorder = Color(0xFFDBDBDB);

  final Color backgroundColor;
  final BorderRadius borderRadius;
  final EdgeInsets padding;
  final double maxHeightFactor;
  final bool showHandle;
  final Color handleColor;
  final Color titleColor;
  final Color subtitleColor;
  final Color dividerColor;
  final Color accentColor;
  final Color dangerColor;
  final Color iconColor;
  final TextStyle titleStyle;
  final TextStyle subtitleStyle;
  final TextStyle actionTitleStyle;
  final TextStyle actionSubtitleStyle;
  final TextStyle sectionHeaderStyle;
  final TextStyle nameStyle;
  final TextStyle statusStyle;
  final TextStyle buttonTextStyle;
  final double buttonHeight;
  final BorderRadius buttonBorderRadius;
  final Color primaryButtonForegroundColor;
  final Color secondaryButtonForegroundColor;
  final Color secondaryButtonBorderColor;
  final double avatarSize;
  final Color hostBadgeColor;
  final TextStyle hostBadgeTextStyle;
  final IconData spotlightIcon;
  final IconData muteIcon;
  final IconData askToUnmuteIcon;
  final IconData removeIcon;
  final IconData unmuteRequestIcon;
  final IconData moreIcon;
  final Color layoutOptionBorderColor;
  final Color layoutOptionSelectedColor;
  final Color layoutOptionSelectedBackgroundColor;
  final BorderRadius layoutOptionBorderRadius;
  final Color layoutDiagramBackgroundColor;
  final Color layoutDiagramSpotlightColor;
  final Color layoutDiagramStripColor;
  final TextStyle layoutOptionTitleStyle;
  final TextStyle layoutOptionSubtitleStyle;
  final Color layoutButtonBackgroundColor;
  final Color layoutButtonForegroundColor;
  final TextStyle layoutButtonTextStyle;
  final IconData layoutButtonIcon;
  final BorderRadius layoutButtonBorderRadius;
}
