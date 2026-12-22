# Spotlight co-host grid: app integration (Phase 1)

The live stream SDK has a new layout for streams with co-hosts:
- The **host is in a full-width tile at the bottom** of the stage.
- **Up to 6 co-hosts** sit above it.
- From the 7th co-host, the last slot becomes a **"+N" tile**. The co-hosts behind it stay live on audio.

The app has to opt in. Without the settings below, nothing changes.

## What the layout does

| People | Co-host rows above the host |
|---|---|
| Host + 1 | 1 |
| Host + 2 | 2 side by side |
| Host + 3 | 3 in a row |
| Host + 4 | 2 + 2 |
| Host + 5 | 3 + 2 |
| Host + 6 | 3 + 3 |
| Host + 7 or more | 5 co-hosts + "+N" tile |

- **Tap a co-host:** they swap into the big tile **on that phone only**. Tap the big tile, the host's small tile or "Back to default" to swap back.
- **Tap "+N":** opens "Everyone on this live". The list shows who is on screen and who is on audio. **Watch** puts that person in the big tile.
- **Name labels:** each tile has a label. The host's has a **HOST** badge, and the mic-off icon sits inside the label.
- **Talking:** whoever is talking gets a white ring.
- **Camera off:** the person's avatar shows with "Camera off".
- **Motion:** tiles slide (240 ms) when people join or leave. New tiles fade in and leaving tiles fade out.
- **Screen share:** the shared screen takes the big tile, and the host's camera moves up into the top row.
- **Chat and buttons:** they don't move, and sit over the host's big tile.
- **Taps elsewhere:** tapping anywhere other than a tile still shows and hides the stream controls, as before.

## 1. Update the SDK dependency

Point `appscrip_live_stream_component` at the branch with the new grid, then run `flutter pub get`:

```yaml
appscrip_live_stream_component:
  git:
    url: https://github.com/appscrip-3embed/live-stream-flutter.git
    ref: bugFix/publisher_grid
```

## 2. Turn the layout on

In `IsmLiveApp.configureInterface`, set **both** `useGridLayoutForMultipleParticipants` and `publisherGridConfig`:

```dart
IsmLiveApp.configureInterface(
  // ...existing settings unchanged...
  streamScreenConfigure: IsmLiveStreamScreenConfigure(
    // ...existing settings unchanged...

    // Required. Without it the SDK stacks publishers in a column.
    useGridLayoutForMultipleParticipants: true,

    // Name labels, HOST badge and the mute icon on tiles.
    showParticipantFullNamesInPublisherGrid: true,

    // Required. Without it you get the old uniform grid.
    // The defaults follow the design: 4 pt gaps, 12 pt corners, 8 pt insets,
    // transparent background over the stream cover.
    publisherGridConfig: const IsmLivePublisherGridConfig(),
  ),
);
```

That's all that is required.

## 3. Optional settings

All of these have design defaults. Only set the ones you need to change.

| Setting | Default | Use it to |
|---|---|---|
| `maxVideoTiles` | `6` (allowed 2–6) | Show fewer co-host videos before "+N". **Testing tip:** `2` shows "+N" from the 3rd co-host, so you need fewer test phones. |
| `padding` | 8 pt on each side | Inset of the tiles from the screen edges, the header and the comment box. |
| `backgroundColor` | transparent | Colour behind and between the tiles. Transparent lets the blurred stream cover show through. |
| `stageBottomInset` | 60 pt + bottom safe area | Space below the tiles for the comment box (plus `padding.bottom`). Change it only if you replace the comment box or use `streamBottomWidgetBuilder`. |
| `respectStreamHeader` | `true` | When `false`, the tiles start at the top of the screen (plus `padding.top`) instead of below the stream header. |
| `enableTapToFocus` | `true` | Turn off tap-to-focus. |
| `showTalkingRing` | `true` | Hide the white talking ring. |
| `showOverflowTile` | `true` | Hide "+N". Co-hosts past the limit are then not shown. |
| `enableHostControls` | `true` | Turn off the Phase 2 host controls (see below). The host then gets Phase 1 tap-to-focus. |
| `defaultSpotlightPosition` | `bottom` | Where the big tile sits until the host picks a layout. |
| `sheetTheme` | design look | Colours, fonts, shapes and icons of the co-host sheets and the Layout button (see "Styling the sheets"). |
| `layoutButtonBuilder` | none | Replace the Layout button with your own widget. |
| `highlightHost`, `hostTileBorder` | 2 pt ring on the big tile | Change or remove the big-tile ring. |
| `tileOverlayBuilder` | none | Draw your own badges on tiles. `info.isSpotlight` (big tile) and `info.isScreenShare` are new. |

**Space above and below the tiles:**
- **Top:** the tiles start below the stream header, plus `padding.top`.
- **Bottom:** they end above the comment box (`stageBottomInset`), plus `padding.bottom`.
- `padding` takes any `EdgeInsets`, so the sides can stay at 8 while the top and bottom change:

```dart
publisherGridConfig: const IsmLivePublisherGridConfig(
  padding: EdgeInsets.fromLTRB(8, 24, 8, 16), // 24 below the header, 16 above the comment box
),
```

- **Your own header:** if it is shorter or taller than the SDK's, set `respectStreamHeader: false` and put its height in `padding.top`. The top is then measured from the top of the screen, status bar included.

**Colour:**
- The HOST badge and the big-tile ring use the live theme's `primaryColor`.
- Without one, they use the design blue `#006CD8`.

## 4. Compatibility

- **Nothing to migrate.** Existing code compiles unchanged.
- **Ignored settings:** the new layout ignores `hostRowFlex`, `focusHost`, `maxColumns`, `rowDistribution` and `twoParticipantAxis`. They are deprecated, so the build shows warnings. Remove them when convenient.
- **`ParticipantWidget`:** `widgetFor` and the participant widgets gained optional parameters only.
- **Unchanged layouts:**
  - single host (full screen);
  - PK battles;
  - RTMP streams;
  - the column layout when `useGridLayoutForMultipleParticipants` is false.

## 5. Test checklist

Use one host phone and co-hosts added through the usual co-publish request flow. Check as both host and viewer.

- [ ] **Rows:** host + 1 to 6 co-hosts give the rows in the table above. The host is always in the big tile at the bottom.
- [ ] **Chat and buttons:** they sit over the big tile and don't cover co-hosts' faces.
- [ ] **"+N" tile** (7+ co-hosts, or more than `maxVideoTiles`):
  - avatars, "+N" and "more on audio" show;
  - co-hosts behind it can still be heard.
- [ ] **"Everyone on this live":** tapping "+N" opens the list, and Watch works.
- [ ] **Tap to focus:**
  - tapping a co-host swaps them into the big tile on that phone only;
  - "Back to default" swaps back.
- [ ] **Empty video:** tapping it still shows and hides the controls.
- [ ] **Joins and leaves:**
  - a joining co-host animates in;
  - a leaving co-host fades out and the others close the gap;
  - if the focused co-host leaves, the layout returns to default.
- [ ] **Talking ring:** it follows whoever is speaking. The mic-off icon shows in the label of muted people.
- [ ] **Camera off:** the avatar shows with "Camera off".
- [ ] **Keyboard:** opening it doesn't break the tiles.
- [ ] **Regression:**
  - single host;
  - PK battle with its V/S animation;
  - RTMP;
  - with `publisherGridConfig` removed, the old grid comes back.

## Phase 2: host controls

On by default whenever `publisherGridConfig` is set. Turn them off with `enableHostControls: false`. Only the host gets them; moderators do not, for now.

**Backend:** needs `PUT /streaming/v2/member/mute`, `PUT /streaming/v2/member/spotlight` and the MQTT events `memberMuteStatusChanged` and `memberSpotlightStatusChanged`. No app code is needed.

### What the host gets

- **Layout** button next to the Live timer (only while there is at least one co-host). It sets the big tile at the bottom or on top for everyone. On top, strip labels move to the top of each tile.
- **Tap a co-host tile** (or ⋯ in "Everyone on this live") to open their sheet:
  - **Spotlight for everyone / Stop spotlight:** puts them in the big tile on every phone. Spotlighting someone on audio brings them on screen.
  - **Mute mic:** turns their mic off. This is a soft mute: they can turn it back on themselves.
  - **Ask to unmute** (when their mic is off): they get a prompt with an Unmute button. Their mic is never turned on remotely.
  - **Remove from live**, after a confirm step.
- **Stop spotlight** pill on the big tile, or a tap on the big tile or on the host's own small tile, returns everyone to the default.
- **Show** (in "Everyone on this live", for co-hosts on audio): swaps them with an on-screen co-host the host picks. This changes the host's phone only.

### Styling the sheets

Every co-host sheet (the host's co-host sheet and its confirm step, Show, Layout, "Everyone on this live", the co-host's unmute prompt) and the Layout button follow `sheetTheme`. Anything you leave out falls back to the live theme (`IsmLiveThemeData`: `backgroundColor`, `primaryColor`, `unselectedTextColor`, `fontFamily`) and then to the design, in light and dark mode. Text styles are merged over the defaults, so you can pass only a colour or a size.

```dart
publisherGridConfig: IsmLivePublisherGridConfig(
  sheetTheme: const IsmLiveCoHostSheetTheme(
    backgroundColor: Color(0xFF1B1B1F),
    titleColor: Colors.white,
    subtitleColor: Colors.white70,
    accentColor: Color(0xFFFF2D55),
    fontFamily: 'Inter',
    titleStyle: TextStyle(fontSize: 18),
    buttonBorderRadius: BorderRadius.all(Radius.circular(24)),
    layoutDiagramSpotlightColor: Color(0x33FF2D55),
    layoutButtonIcon: Icons.grid_view_rounded,
  ),
),
```

The groups of settings:

| Group | Settings |
|---|---|
| Surface | `backgroundColor`, `borderRadius`, `padding`, `maxHeightFactor`, `showHandle`, `handleColor` |
| Colours | `titleColor`, `subtitleColor`, `dividerColor`, `accentColor`, `dangerColor`, `iconColor` |
| Text | `fontFamily`, `titleStyle`, `subtitleStyle`, `actionTitleStyle`, `actionSubtitleStyle`, `sectionHeaderStyle`, `nameStyle`, `statusStyle`, `buttonTextStyle` |
| Buttons | `buttonHeight`, `buttonBorderRadius`, `primaryButtonForegroundColor`, `secondaryButtonForegroundColor`, `secondaryButtonBorderColor` |
| People | `avatarSize`, `hostBadgeColor`, `hostBadgeTextStyle` |
| Icons | `spotlightIcon`, `muteIcon`, `askToUnmuteIcon`, `removeIcon`, `unmuteRequestIcon`, `moreIcon` |
| Layout sheet | `layoutOptionBorderColor`, `layoutOptionSelectedColor`, `layoutOptionSelectedBackgroundColor`, `layoutOptionBorderRadius`, `layoutDiagramBackgroundColor`, `layoutDiagramSpotlightColor`, `layoutDiagramStripColor`, `layoutOptionTitleStyle`, `layoutOptionSubtitleStyle` |
| Layout button | `layoutButtonBackgroundColor`, `layoutButtonForegroundColor`, `layoutButtonTextStyle`, `layoutButtonIcon`, `layoutButtonBorderRadius` |

To replace the Layout button entirely, use `layoutButtonBuilder`. It is only called when the button would show, and its callback opens the SDK's layout sheet:

```dart
layoutButtonBuilder: (context, position, openLayoutSheet) => IconButton(
  icon: const Icon(Icons.view_quilt_rounded, color: Colors.white),
  onPressed: openLayoutSheet,
),
```

To match the sheets in your own UI, read the resolved values with `IsmLiveCoHostSheetStyle.of(context)`.

### What viewers and co-hosts see

- The big tile and the layout follow the host within about a second.
- Tap to focus still works and still changes only that phone. "Back to default" returns to the host's choice.
- A co-host who is muted by the host sees "The host muted you".

### How it syncs

Every Spotlight or Layout change sends one spotlight call with the whole state: `memberId` is the big-tile person (the host when nobody is spotlighted), `spotlighted` is true for a co-host, and `position` is `top` or `bottom`. Every phone, the host's included, applies the MQTT event. The host's phone updates straight away and rolls back with a toast if the call fails.

### Known limitations

- **Late joiners:** `GET /streaming/v2/members` returns `isSpotlighted` per member and a top-level `spotlightPosition`. The SDK applies both when it loads the members, so someone who joins mid-stream sees the current stage.
- **Ask to unmute** sends a mute followed by an unmute when the server already thinks the co-host is unmuted (for example after they muted themselves), because the backend sends no event for a call that changes nothing. A dedicated "ask to unmute" event from the backend would remove the extra call.
- **If the spotlighted co-host leaves**, every phone returns to the default.

### Test checklist (Phase 2)

Use one host, 2 or 3 co-hosts and one viewer. `maxVideoTiles: 2` reaches "+N" with fewer phones.

- [ ] **Layout:** Top on the host flips the viewer within about a second, and the labels move.
- [ ] **Spotlight:** spotlighting a co-host swaps the big tile on every phone. Stop spotlight reverts. Spotlighting someone on audio brings them on screen.
- [ ] **Viewer focus:** still overrides on the viewer's own phone only.
- [ ] **Mute:** the co-host's mic goes off and the mic-off icon shows everywhere. The co-host can unmute themselves.
- [ ] **Ask to unmute:** the co-host gets the prompt, both after a host mute and after muting themselves.
- [ ] **Remove:** works after the confirm step.
- [ ] **Show:** swaps on the host's phone only.
- [ ] **Departures:** if the spotlighted co-host leaves, everyone returns to the default.
- [ ] **`enableHostControls: false`:** no Layout button, and the host gets tap-to-focus.
- [ ] **Regression:** the Phase 1 checklist, single host, PK battle and RTMP.

## Still not done

- **Polish:**
  - "Reconnecting…" hold for dropped co-hosts;
  - chat messages such as "Co-host 3 has joined";
  - cropping video 30% from the top.
- **Known dependency:** the talking ring is only correct when viewers hear every co-host. Ticket TA-4701 (viewers hear only one host) affects this.
