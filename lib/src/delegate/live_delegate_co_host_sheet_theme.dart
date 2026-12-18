part of '../live_delegate.dart';

/// Builds a custom Layout button for the stream header (host only, see
/// [IsmLivePublisherGridConfig.layoutButtonBuilder]). Call [openLayoutSheet]
/// to open the SDK's layout sheet; [position] is the current layout.
typedef IsmLiveLayoutButtonBuilder = Widget Function(
  BuildContext context,
  IsmLiveSpotlightPosition position,
  VoidCallback openLayoutSheet,
);

/// Look of the co-host grid sheets: the host's co-host sheet (Spotlight /
/// Mute / Ask to unmute / Remove and its confirm step), the Show swap sheet,
/// the Layout sheet, "Everyone on this live", the co-host's "The host asked
/// you to unmute" prompt, and the Layout button in the stream header.
///
/// Set it on [IsmLivePublisherGridConfig.sheetTheme]. Every value is
/// optional; anything left `null` falls back to the live theme
/// ([IsmLiveThemeData]) and then to the design defaults, in light and dark
/// mode. Text styles are merged over the defaults, so passing only a colour
/// or a font size keeps the rest.
@immutable
class IsmLiveCoHostSheetTheme {
  const IsmLiveCoHostSheetTheme({
    this.backgroundColor,
    this.borderRadius,
    this.padding,
    this.maxHeightFactor,
    this.showHandle,
    this.handleColor,
    this.titleColor,
    this.subtitleColor,
    this.dividerColor,
    this.accentColor,
    this.dangerColor,
    this.iconColor,
    this.fontFamily,
    this.titleStyle,
    this.subtitleStyle,
    this.actionTitleStyle,
    this.actionSubtitleStyle,
    this.sectionHeaderStyle,
    this.nameStyle,
    this.statusStyle,
    this.buttonTextStyle,
    this.buttonHeight,
    this.buttonBorderRadius,
    this.primaryButtonForegroundColor,
    this.secondaryButtonForegroundColor,
    this.secondaryButtonBorderColor,
    this.avatarSize,
    this.hostBadgeColor,
    this.hostBadgeTextStyle,
    this.spotlightIcon,
    this.muteIcon,
    this.askToUnmuteIcon,
    this.removeIcon,
    this.unmuteRequestIcon,
    this.moreIcon,
    this.layoutOptionBorderColor,
    this.layoutOptionSelectedColor,
    this.layoutOptionSelectedBackgroundColor,
    this.layoutOptionBorderRadius,
    this.layoutDiagramBackgroundColor,
    this.layoutDiagramSpotlightColor,
    this.layoutDiagramStripColor,
    this.layoutOptionTitleStyle,
    this.layoutOptionSubtitleStyle,
    this.layoutButtonBackgroundColor,
    this.layoutButtonForegroundColor,
    this.layoutButtonTextStyle,
    this.layoutButtonIcon,
    this.layoutButtonBorderRadius,
  });

  // ---- Sheet surface ----

  /// Sheet background. Default: live theme `backgroundColor`, else white
  /// (dark mode `#121212`).
  final Color? backgroundColor;

  /// Sheet corners. Default: top corners of
  /// `IsmLiveDelegate.bottomSheetBorderRadius`, else 16.
  final BorderRadius? borderRadius;

  /// Inner padding of the sheets. Default: 16 at the sides and bottom, 8 on
  /// top (above the drag handle).
  final EdgeInsets? padding;

  /// Tallest a sheet may be, as a fraction of the screen height. Default 0.85.
  final double? maxHeightFactor;

  /// Show the drag handle. Default `true`.
  final bool? showHandle;

  /// Drag handle colour. Default `#DBDBDB`.
  final Color? handleColor;

  // ---- Colours ----

  /// Titles, names and action labels. Default navy `#001E57` (dark: white).
  final Color? titleColor;

  /// Subtitles and status lines. Default: live theme `unselectedTextColor`,
  /// else grey.
  final Color? subtitleColor;

  /// Dividers between rows. Default `#E4E8EF` (dark: `#2A2A2A`).
  final Color? dividerColor;

  /// Selected layout, Show / Watch buttons, talking ring, filled buttons.
  /// Default: live theme `primaryColor`, else `#006CD8`.
  final Color? accentColor;

  /// "Remove from live" and its confirm button. Default `#C62828`.
  final Color? dangerColor;

  /// Icons of the action rows and the ⋯ button. Default: [titleColor].
  final Color? iconColor;

  // ---- Text ----

  /// Font of every text in the sheets. Default: live theme `fontFamily`.
  final String? fontFamily;

  /// Sheet titles ("Stage layout", the co-host's name, confirm question).
  final TextStyle? titleStyle;

  /// Text under sheet titles.
  final TextStyle? subtitleStyle;

  /// Action row labels ("Spotlight for everyone", "Mute mic"…).
  final TextStyle? actionTitleStyle;

  /// Text under action row labels.
  final TextStyle? actionSubtitleStyle;

  /// "ON SCREEN · 3" / "ON AUDIO · 2" headers in "Everyone on this live".
  final TextStyle? sectionHeaderStyle;

  /// Person names in list rows.
  final TextStyle? nameStyle;

  /// "Mic on · Camera off" lines in list rows.
  final TextStyle? statusStyle;

  /// Labels of the sheet buttons (Cancel, Remove, Done, Back, Unmute…) and of
  /// the Show / Watch / Move to audio actions.
  final TextStyle? buttonTextStyle;

  // ---- Buttons ----

  /// Height of the full-width sheet buttons. Default 48.
  final double? buttonHeight;

  /// Corners of the sheet buttons. Default 8.
  final BorderRadius? buttonBorderRadius;

  /// Text on filled buttons (Remove, Unmute). Default white.
  final Color? primaryButtonForegroundColor;

  /// Text on outlined buttons (Cancel, Done, Back, Not now). Default:
  /// [titleColor].
  final Color? secondaryButtonForegroundColor;

  /// Border of outlined buttons. Default `#DBDBDB`.
  final Color? secondaryButtonBorderColor;

  // ---- People ----

  /// Avatar size in sheet headers and list rows. Default 40.
  final double? avatarSize;

  /// Host badge background in "Everyone on this live". Default: [accentColor].
  final Color? hostBadgeColor;

  /// Host badge text.
  final TextStyle? hostBadgeTextStyle;

  // ---- Icons ----

  /// "Spotlight for everyone" / "Stop spotlight".
  final IconData? spotlightIcon;

  /// "Mute mic".
  final IconData? muteIcon;

  /// "Ask to unmute", and the icon of the co-host's unmute prompt unless
  /// [unmuteRequestIcon] is set.
  final IconData? askToUnmuteIcon;

  /// "Remove from live".
  final IconData? removeIcon;

  /// Icon of the co-host's "The host asked you to unmute" prompt.
  final IconData? unmuteRequestIcon;

  /// ⋯ button in "Everyone on this live" and on co-host tiles.
  final IconData? moreIcon;

  // ---- Layout sheet ----

  /// Border of an unselected layout card. Default `#DBDBDB`.
  final Color? layoutOptionBorderColor;

  /// Border, check badge and big-tile outline of the selected layout card.
  /// Default: [accentColor].
  final Color? layoutOptionSelectedColor;

  /// Background of the selected layout card. Default: the selected colour at
  /// 6% opacity.
  final Color? layoutOptionSelectedBackgroundColor;

  /// Corners of the layout cards. Default 12.
  final BorderRadius? layoutOptionBorderRadius;

  /// Phone background in the layout diagrams. Default `#F6F6F6`.
  final Color? layoutDiagramBackgroundColor;

  /// Big tile in the layout diagrams. Default `#CFE2F8`.
  final Color? layoutDiagramSpotlightColor;

  /// Small tiles in the layout diagrams. Default `#E4E8EF`.
  final Color? layoutDiagramStripColor;

  /// Layout card labels ("Spotlight at bottom").
  final TextStyle? layoutOptionTitleStyle;

  /// Text under layout card labels.
  final TextStyle? layoutOptionSubtitleStyle;

  // ---- Layout button (stream header) ----

  /// Background of the Layout button. Default `Colors.black12`, like the
  /// member count next to it.
  final Color? layoutButtonBackgroundColor;

  /// Icon and text colour of the Layout button. Default white.
  final Color? layoutButtonForegroundColor;

  /// Layout button text.
  final TextStyle? layoutButtonTextStyle;

  /// Layout button icon. Default `Icons.dashboard_outlined`.
  final IconData? layoutButtonIcon;

  /// Layout button corners. Default 8.
  final BorderRadius? layoutButtonBorderRadius;

  IsmLiveCoHostSheetTheme copyWith({
    Color? backgroundColor,
    BorderRadius? borderRadius,
    EdgeInsets? padding,
    double? maxHeightFactor,
    bool? showHandle,
    Color? handleColor,
    Color? titleColor,
    Color? subtitleColor,
    Color? dividerColor,
    Color? accentColor,
    Color? dangerColor,
    Color? iconColor,
    String? fontFamily,
    TextStyle? titleStyle,
    TextStyle? subtitleStyle,
    TextStyle? actionTitleStyle,
    TextStyle? actionSubtitleStyle,
    TextStyle? sectionHeaderStyle,
    TextStyle? nameStyle,
    TextStyle? statusStyle,
    TextStyle? buttonTextStyle,
    double? buttonHeight,
    BorderRadius? buttonBorderRadius,
    Color? primaryButtonForegroundColor,
    Color? secondaryButtonForegroundColor,
    Color? secondaryButtonBorderColor,
    double? avatarSize,
    Color? hostBadgeColor,
    TextStyle? hostBadgeTextStyle,
    IconData? spotlightIcon,
    IconData? muteIcon,
    IconData? askToUnmuteIcon,
    IconData? removeIcon,
    IconData? unmuteRequestIcon,
    IconData? moreIcon,
    Color? layoutOptionBorderColor,
    Color? layoutOptionSelectedColor,
    Color? layoutOptionSelectedBackgroundColor,
    BorderRadius? layoutOptionBorderRadius,
    Color? layoutDiagramBackgroundColor,
    Color? layoutDiagramSpotlightColor,
    Color? layoutDiagramStripColor,
    TextStyle? layoutOptionTitleStyle,
    TextStyle? layoutOptionSubtitleStyle,
    Color? layoutButtonBackgroundColor,
    Color? layoutButtonForegroundColor,
    TextStyle? layoutButtonTextStyle,
    IconData? layoutButtonIcon,
    BorderRadius? layoutButtonBorderRadius,
  }) =>
      IsmLiveCoHostSheetTheme(
        backgroundColor: backgroundColor ?? this.backgroundColor,
        borderRadius: borderRadius ?? this.borderRadius,
        padding: padding ?? this.padding,
        maxHeightFactor: maxHeightFactor ?? this.maxHeightFactor,
        showHandle: showHandle ?? this.showHandle,
        handleColor: handleColor ?? this.handleColor,
        titleColor: titleColor ?? this.titleColor,
        subtitleColor: subtitleColor ?? this.subtitleColor,
        dividerColor: dividerColor ?? this.dividerColor,
        accentColor: accentColor ?? this.accentColor,
        dangerColor: dangerColor ?? this.dangerColor,
        iconColor: iconColor ?? this.iconColor,
        fontFamily: fontFamily ?? this.fontFamily,
        titleStyle: titleStyle ?? this.titleStyle,
        subtitleStyle: subtitleStyle ?? this.subtitleStyle,
        actionTitleStyle: actionTitleStyle ?? this.actionTitleStyle,
        actionSubtitleStyle: actionSubtitleStyle ?? this.actionSubtitleStyle,
        sectionHeaderStyle: sectionHeaderStyle ?? this.sectionHeaderStyle,
        nameStyle: nameStyle ?? this.nameStyle,
        statusStyle: statusStyle ?? this.statusStyle,
        buttonTextStyle: buttonTextStyle ?? this.buttonTextStyle,
        buttonHeight: buttonHeight ?? this.buttonHeight,
        buttonBorderRadius: buttonBorderRadius ?? this.buttonBorderRadius,
        primaryButtonForegroundColor:
            primaryButtonForegroundColor ?? this.primaryButtonForegroundColor,
        secondaryButtonForegroundColor: secondaryButtonForegroundColor ??
            this.secondaryButtonForegroundColor,
        secondaryButtonBorderColor:
            secondaryButtonBorderColor ?? this.secondaryButtonBorderColor,
        avatarSize: avatarSize ?? this.avatarSize,
        hostBadgeColor: hostBadgeColor ?? this.hostBadgeColor,
        hostBadgeTextStyle: hostBadgeTextStyle ?? this.hostBadgeTextStyle,
        spotlightIcon: spotlightIcon ?? this.spotlightIcon,
        muteIcon: muteIcon ?? this.muteIcon,
        askToUnmuteIcon: askToUnmuteIcon ?? this.askToUnmuteIcon,
        removeIcon: removeIcon ?? this.removeIcon,
        unmuteRequestIcon: unmuteRequestIcon ?? this.unmuteRequestIcon,
        moreIcon: moreIcon ?? this.moreIcon,
        layoutOptionBorderColor:
            layoutOptionBorderColor ?? this.layoutOptionBorderColor,
        layoutOptionSelectedColor:
            layoutOptionSelectedColor ?? this.layoutOptionSelectedColor,
        layoutOptionSelectedBackgroundColor:
            layoutOptionSelectedBackgroundColor ??
                this.layoutOptionSelectedBackgroundColor,
        layoutOptionBorderRadius:
            layoutOptionBorderRadius ?? this.layoutOptionBorderRadius,
        layoutDiagramBackgroundColor:
            layoutDiagramBackgroundColor ?? this.layoutDiagramBackgroundColor,
        layoutDiagramSpotlightColor:
            layoutDiagramSpotlightColor ?? this.layoutDiagramSpotlightColor,
        layoutDiagramStripColor:
            layoutDiagramStripColor ?? this.layoutDiagramStripColor,
        layoutOptionTitleStyle:
            layoutOptionTitleStyle ?? this.layoutOptionTitleStyle,
        layoutOptionSubtitleStyle:
            layoutOptionSubtitleStyle ?? this.layoutOptionSubtitleStyle,
        layoutButtonBackgroundColor:
            layoutButtonBackgroundColor ?? this.layoutButtonBackgroundColor,
        layoutButtonForegroundColor:
            layoutButtonForegroundColor ?? this.layoutButtonForegroundColor,
        layoutButtonTextStyle:
            layoutButtonTextStyle ?? this.layoutButtonTextStyle,
        layoutButtonIcon: layoutButtonIcon ?? this.layoutButtonIcon,
        layoutButtonBorderRadius:
            layoutButtonBorderRadius ?? this.layoutButtonBorderRadius,
      );
}
