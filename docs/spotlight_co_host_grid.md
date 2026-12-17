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
| `enableTapToFocus` | `true` | Turn off tap-to-focus. |
| `showTalkingRing` | `true` | Hide the white talking ring. |
| `showOverflowTile` | `true` | Hide "+N". Co-hosts past the limit are then not shown. |
| `highlightHost`, `hostTileBorder` | 2 pt ring on the big tile | Change or remove the big-tile ring. |
| `tileOverlayBuilder` | none | Draw your own badges on tiles. `info.isSpotlight` (big tile) and `info.isScreenShare` are new. |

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

## Not in Phase 1

- **Host controls for everyone:** the Layout button (spotlight bottom/top), "Spotlight for everyone", the host Mute / Ask to unmute / Remove sheet, and "Show" to swap someone on audio onto the screen.
- **Syncing to viewers:** in Phase 1, focus only changes the phone where someone tapped.
- **Polish:**
  - "Reconnecting…" hold for dropped co-hosts;
  - chat messages such as "Co-host 3 has joined";
  - cropping video 30% from the top.
- **Known dependency:** the talking ring is only correct when viewers hear every co-host. Ticket TA-4701 (viewers hear only one host) affects this.
