import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Konfigurasi URL API & Backend `acpair_pelanggan`.
///
/// Mendukung override per lingkungan saat build/run:
/// - `--dart-define=BASE_URL=https://api.example.com/api` (atau tanpa `/api`)
/// - `--dart-define=API_BASE_URL=https://api.example.com` (kompatibilitas lama)
/// - `--dart-define=API_PORT=8000`
///
/// Jika tidak di-override, host dipilih otomatis berdasarkan platform:
/// - Web/Chrome: `http://127.0.0.1:8000`
/// - Android Emulator: `http://10.0.2.2:8000`
/// - Desktop/iOS Simulator: `http://127.0.0.1:8000`
class ApiConfig {
  ApiConfig._();

  static const String _envBaseUrl = String.fromEnvironment('BASE_URL');
  static const String _envLegacyBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );
  static const int defaultPort = int.fromEnvironment(
    'API_PORT',
    defaultValue: 8000,
  );

  /// Mengembalikan base URL backend (tanpa `/api`) sesuai lingkungan/platform.
  static String getBaseUrl({
    int port = defaultPort,
    String? overrideBaseUrl,
  }) {
    final rawOverride = (overrideBaseUrl ?? '').trim().isNotEmpty
        ? overrideBaseUrl!.trim()
        : (_envBaseUrl.trim().isNotEmpty
            ? _envBaseUrl.trim()
            : _envLegacyBaseUrl.trim());

    if (rawOverride.isNotEmpty) {
      var normalized = rawOverride;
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

  /// Menormalisasi URL absolut host lokal (`127.0.0.1`, `localhost`, `10.0.2.2`)
  /// atau path relatif (`/storage/...`) agar mengarah ke origin aktif di [ApiConfig].
  static String resolveUrl(String rawUrl, {String? overrideBaseUrl}) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return trimmed;

    final apiOrigin = getBaseUrl(overrideBaseUrl: overrideBaseUrl);
    final originUri = Uri.tryParse(apiOrigin);

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final parsed = Uri.tryParse(trimmed);
      if (parsed != null &&
          originUri != null &&
          (parsed.host == '127.0.0.1' ||
              parsed.host == 'localhost' ||
              parsed.host == '10.0.2.2')) {
        return Uri(
          scheme: originUri.scheme,
          host: originUri.host,
          port: originUri.hasPort ? originUri.port : null,
          path: parsed.path,
          query: parsed.hasQuery ? parsed.query : null,
        ).toString();
      }
      return trimmed;
    }

    if (trimmed.startsWith('/')) {
      return '$apiOrigin$trimmed';
    }

    return trimmed;
  }
}
