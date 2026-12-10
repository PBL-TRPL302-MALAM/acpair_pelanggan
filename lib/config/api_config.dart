import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Konfigurasi URL API & Backend `acpair_pelanggan`.
///
/// Mendukung override per lingkungan saat build/run:
/// - `--dart-define=API_BASE_URL=https://api.example.com`
/// - `--dart-define=API_PORT=8000`
///
/// Jika tidak di-override, host dipilih otomatis berdasarkan platform:
/// - Web/Chrome: `http://127.0.0.1:8000`
/// - Android Emulator: `http://10.0.2.2:8000`
/// - Desktop/iOS Simulator: `http://127.0.0.1:8000`
class ApiConfig {
  ApiConfig._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const int defaultPort = int.fromEnvironment(
    'API_PORT',
    defaultValue: 8000,
  );

  /// Mengembalikan base URL backend (tanpa `/api`) sesuai lingkungan/platform.
  static String getBaseUrl({int port = defaultPort}) {
    final overrideUrl = _envBaseUrl.trim();
    if (overrideUrl.isNotEmpty) {
      var normalized = overrideUrl;
      while (normalized.endsWith('/')) {
        normalized = normalized.substring(0, normalized.length - 1);
      }
      if (normalized.endsWith('/api')) {
        normalized = normalized.substring(0, normalized.length - 4);
      }
      return normalized;
    }

    if (kIsWeb) {
      return 'http://127.0.0.1:$port';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:$port';
    }

    return 'http://127.0.0.1:$port';
  }

  /// Mengembalikan base URL lengkap untuk endpoint REST API (`/api`).
  static String get apiBaseUrl => '${getBaseUrl()}/api';
}
