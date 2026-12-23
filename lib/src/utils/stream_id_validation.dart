/// Stream identifier checks shared across views (headers, overlays, inputs).
class IsmLiveStreamId {
  const IsmLiveStreamId._();

  /// Id the backend sends while a real stream id is not available yet.
  static const String _placeholder = '000000000000000000000000';

  /// Returns true when [streamId] is non-blank and not the backend placeholder
  /// (24 zeros).
  static bool isValid(String? streamId) =>
      streamId != null &&
      streamId.trim().isNotEmpty &&
      !streamId.contains(_placeholder);
}
