# Appscrip LiveStream Component

## Unreleased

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
