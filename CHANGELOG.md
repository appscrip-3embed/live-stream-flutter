# Appscrip LiveStream Component

## Unreleased

- Spotlight co-host grid: when `publisherGridConfig` is set (and the stream is
  not a PK battle), the stage now shows the host in a full-width tile at the
  bottom with up to 6 co-host tiles above it (rows 1 / 2 / 3, 2+2, 3+2, 3+3).
  From 7 co-hosts the last slot becomes a "+N" tile; those co-hosts stay live
  on audio and are listed in the new "Everyone on this live" sheet
  (`IsmLiveCoHostPeopleSheet`). Tap a co-host to put them in the spotlight on
  your own screen; tap again or "Back to default" to return. Name labels carry
  a HOST badge and the mic-off icon; whoever is talking gets a white ring.
  Without `publisherGridConfig`, the default grid, the column layout, PK,
  RTMP and single-publisher views are unchanged.
- `IsmLivePublisherGridConfig`: new `maxVideoTiles`, `stageBottomInset`,
  `enableTapToFocus`, `showTalkingRing` and `showOverflowTile`.
  `twoParticipantAxis`, `maxColumns`, `rowDistribution`, `focusHost` and
  `hostRowFlex` are deprecated: the spotlight layout ignores them.
- `IsmLivePublisherTileInfo`: new `isSpotlight` and `isScreenShare`.
- `ParticipantWidget.widgetFor` and the local/remote participant widgets take
  optional `showCenteredMuteBadge` (default `true`) and `cameraOffCaption`.
- New `IsmLivePublisherGrid.handleTap` and the pure `IsmLiveSpotlightLayout`
  helpers (including `IsmLiveSpotlightLayout.stageRect`).
- Spotlight co-host grid: the stage now ends `padding.bottom` (8 pt) above the
  comment box. It used to end about top + bottom safe area too high (~93 pt on
  a Dynamic Island iPhone), leaving an empty band. Apps that compensated with
  `stageBottomInset` (e.g. `60.sp + 8 - viewPadding.top`) should remove it.
- `IsmLivePublisherGridConfig.backgroundColor` now defaults to
  `Colors.transparent` (was black), so the stream cover shows behind the tiles.
- `IsmLivePublisherGridConfig.padding` now defaults to `EdgeInsets.all(8)`
  (was 4), matching the design.
- Recording player: the stream cover image now also shows behind the
  "failed to load" message, and is served from the same image cache as the
  stream listing.
- Added `onError` (`IsmLiveErrorCallback` / `IsmLiveSdkError`) to
  `IsmLiveApp.configureInterface` for reporting API, MQTT, LiveKit and internal
  SDK failures (e.g. to Sentry).
- `ism_live_api_result` is now also emitted (with `has_error: true` and
  `error_type`) for timeouts, exceptions and no-internet failures.
- Security: `ism_live_api_result` no longer includes `userToken`, `licenseKey`,
  `appSecret`, `userSecret`, `Authorization` or `rtcToken` headers; the cURL
  request log is debug-only; MQTT credentials are no longer printed.

## 0.0.1

- TODO: Describe initial release.
