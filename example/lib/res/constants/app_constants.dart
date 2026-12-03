import 'dart:convert';

import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter/services.dart';

/// `AppConstants` is a singleton class with all static variables.
///
/// It contains all constants that are to be used within the project.
///
/// Project credentials are not committed. Copy
/// `example/secrets.json.example` → `example/secrets.json` and fill values.
///
/// Two ways those values reach login (reuse this class; do not read the file
/// anywhere else):
/// 1. [load] reads the bundled `secrets.json` asset at startup. This is what
///    a normal `flutter run` uses, so `licenseKey` and `appSecret` are not
///    blank on authenticate.
/// 2. `--dart-define-from-file=secrets.json` still wins when it was passed
///    at compile time. [load] leaves those non-empty values alone.
///
/// A full restart is required after editing `secrets.json`. Hot reload does
/// not rebuild the asset bundle.
class AppConstants {
  const AppConstants._();

  static const String appName = 'Appscrip Live Stream Example';

  static const Duration timeOutDuration = Duration(seconds: 60);

  /// Asset key declared in `example/pubspec.yaml`. Same file as
  /// `example/secrets.json` (gitignored).
  static const String secretsAsset = 'secrets.json';

  // Seeded from --dart-define / --dart-define-from-file. [load] fills any
  // blank field from [secretsAsset].
  static String userSecret = const String.fromEnvironment('ISM_USER_SECRET');
  static String appSecret = const String.fromEnvironment('ISM_APP_SECRET');
  static String accountId = const String.fromEnvironment('ISM_ACCOUNT_ID');
  static String keySetId = const String.fromEnvironment('ISM_KEYSET_ID');
  static String projectId = const String.fromEnvironment('ISM_PROJECT_ID');
  static String licenseKey = const String.fromEnvironment('ISM_LICENSE_KEY');

  static const String mqttHost = 'connections.isometrik.ai';
  static const int mqttPort = 2086;

  /// True when every required project credential is available.
  static bool get hasProjectConfig =>
      userSecret.isNotEmpty &&
      appSecret.isNotEmpty &&
      accountId.isNotEmpty &&
      keySetId.isNotEmpty &&
      projectId.isNotEmpty &&
      licenseKey.isNotEmpty;

  /// Loads [secretsAsset] when compile-time defines did not supply credentials.
  ///
  /// Call once from `main` after `WidgetsFlutterBinding.ensureInitialized`,
  /// before login. Login headers in `Utility.secretHeader` read these fields.
  static Future<void> load() async {
    if (hasProjectConfig) return;
    try {
      final raw = await rootBundle.loadString(secretsAsset);
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final map = Map<String, dynamic>.from(decoded);
      userSecret = _orCurrent(map['ISM_USER_SECRET'], userSecret);
      appSecret = _orCurrent(map['ISM_APP_SECRET'], appSecret);
      accountId = _orCurrent(map['ISM_ACCOUNT_ID'], accountId);
      keySetId = _orCurrent(map['ISM_KEYSET_ID'], keySetId);
      projectId = _orCurrent(map['ISM_PROJECT_ID'], projectId);
      licenseKey = _orCurrent(map['ISM_LICENSE_KEY'], licenseKey);
    } catch (e, st) {
      // Missing file: developer has not copied secrets.json.example yet, or
      // this build was made before the asset was added. Login stays blocked
      // via [ensureProjectConfig] instead of sending blank headers.
      IsmLiveLog.error('Could not load $secretsAsset: $e', st);
    }
  }

  /// Keeps a compile-time value when it is already set.
  static String _orCurrent(Object? value, String current) {
    if (current.isNotEmpty) return current;
    final next = value?.toString().trim() ?? '';
    return next.isEmpty ? current : next;
  }

  /// Throws if credentials are still missing after [load].
  static void ensureProjectConfig() {
    if (hasProjectConfig) return;
    throw StateError(
      'Missing Isometrik project config. Copy example/secrets.json.example '
      'to example/secrets.json, fill in values, then stop the app and run '
      'it again. Hot reload does not pick up secrets.json.',
    );
  }
}
