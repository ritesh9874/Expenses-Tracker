import 'package:flutter/foundation.dart';

class ApiConfig {
  const ApiConfig._();

  /// Returns a sensible default backend URL for the active platform.
  /// Override at runtime from Settings or with `--dart-define=API_BASE_URL=...`.
  static String get defaultBaseUrl {
    const defined = String.fromEnvironment('API_BASE_URL');
    if (defined.isNotEmpty) {
      return defined;
    }
    if (kIsWeb) {
      final host = Uri.base.host;
      if (host.isNotEmpty && host != 'localhost' && host != '127.0.0.1') {
        // When hosted online (e.g. Vercel), call the same-origin /api routes.
        return Uri.base.origin;
      }
      return 'http://127.0.0.1:8000';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Android emulator maps 10.0.2.2 to the host machine's localhost.
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }
}
