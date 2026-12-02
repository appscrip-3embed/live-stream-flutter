/// Host app error reporting (e.g. Sentry / Crashlytics).
///
/// Set via `IsmLiveApp.configureInterface(onError: ...)`. The callback is
/// invoked for API failures, MQTT/LiveKit connection problems and internal
/// SDK exceptions. All string fields are sanitized: tokens, secrets and
/// credentials are never included.
typedef IsmLiveErrorCallback = void Function(IsmLiveSdkError error);

/// Subsystem where the error originated.
enum IsmLiveErrorSource {
  api('api'),
  mqtt('mqtt'),
  livekit('livekit'),
  internal('internal');

  const IsmLiveErrorSource(this.value);
  final String value;
}

/// Coarse classification of the error.
enum IsmLiveErrorType {
  timeout('timeout'),
  noInternet('no_internet'),
  http4xx('http_4xx'),
  http5xx('http_5xx'),
  exception('exception'),
  disconnect('disconnect');

  const IsmLiveErrorType(this.value);
  final String value;

  /// Maps an HTTP status code to [http5xx], [http4xx] or [exception].
  static IsmLiveErrorType fromStatusCode(int? statusCode) {
    if (statusCode == null) return IsmLiveErrorType.exception;
    if (statusCode >= 500) return IsmLiveErrorType.http5xx;
    if (statusCode >= 400) return IsmLiveErrorType.http4xx;
    return IsmLiveErrorType.exception;
  }
}

/// A single SDK failure delivered to [IsmLiveErrorCallback].
class IsmLiveSdkError {
  const IsmLiveSdkError({
    required this.source,
    required this.operation,
    required this.errorType,
    this.endpoint,
    this.method,
    this.statusCode,
    this.durationMs,
    this.message,
    this.streamId,
    this.disconnectReason,
    this.exception,
    this.stackTrace,
  });

  /// Maximum length of [message].
  static const int maxMessageLength = 160;

  final IsmLiveErrorSource source;

  /// Short stable identifier of what failed, e.g. `api_request`,
  /// `mqtt_connect`, `livekit_room_connect`, `StreamViewModel.getStreams`.
  final String operation;

  final IsmLiveErrorType errorType;

  /// API path only (no host, no query string).
  final String? endpoint;

  /// HTTP method, e.g. `GET`.
  final String? method;

  final int? statusCode;
  final int? durationMs;

  /// Sanitized, truncated to [maxMessageLength] characters.
  final String? message;

  final String? streamId;

  /// LiveKit `DisconnectReason` name, MQTT return code, or `broker_or_network`.
  final String? disconnectReason;

  /// The original exception, or an [IsmLiveRedactedException] when its text
  /// contained a secret.
  final Object? exception;
  final StackTrace? stackTrace;

  /// All fields except [exception] and [stackTrace]; suitable for
  /// tags / extras. Null fields are omitted.
  Map<String, dynamic> toMap() => <String, dynamic>{
        'source': source.value,
        'operation': operation,
        'error_type': errorType.value,
        if (endpoint != null) 'endpoint': endpoint,
        if (method != null) 'method': method,
        if (statusCode != null) 'status_code': statusCode,
        if (durationMs != null) 'duration_ms': durationMs,
        if (message != null) 'message': message,
        if (streamId != null) 'stream_id': streamId,
        if (disconnectReason != null) 'disconnect_reason': disconnectReason,
      };

  @override
  String toString() => 'IsmLiveSdkError(${toMap()})';

  static final RegExp _jwt =
      RegExp(r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]*');
  static final RegExp _secretParam = RegExp(
    r'((?:access_token|token|rtcToken|userToken|password|secret|licenseKey|appSecret|userSecret)=)[^&\s"]+',
    caseSensitive: false,
  );

  /// Removes tokens / secrets from [input] and truncates it to
  /// [maxMessageLength] characters.
  static String sanitize(String input) {
    var out = redact(input).trim();
    if (out.length > maxMessageLength) {
      out = out.substring(0, maxMessageLength);
    }
    return out;
  }

  /// Removes tokens / secrets from [input] without truncating.
  static String redact(String input) => input
      .replaceAll(_jwt, '[redacted]')
      .replaceAllMapped(_secretParam, (m) => '${m[1]}[redacted]');

  /// Returns [path] without scheme/host and without query string.
  static String endpointPath(String path) {
    var p = path;
    final q = p.indexOf('?');
    if (q >= 0) p = p.substring(0, q);
    final uri = Uri.tryParse(p);
    if (uri != null && uri.hasScheme) return uri.path;
    return p;
  }
}

/// Stand-in for an exception whose `toString()` contained a secret.
class IsmLiveRedactedException implements Exception {
  const IsmLiveRedactedException(this.type, this.message);

  /// `runtimeType` of the original exception.
  final String type;

  /// Redacted `toString()` of the original exception.
  final String message;

  @override
  String toString() => '$type: $message';
}
