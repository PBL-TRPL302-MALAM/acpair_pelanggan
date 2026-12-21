/// Konfigurasi URL API & Backend `acpair_pelanggan`.
///
/// Default mengarah ke server Railway production:
/// `https://acpair.up.railway.app` (API: `https://acpair.up.railway.app/api`).
///
/// Mendukung override per lingkungan saat build/run:
/// - `--dart-define=BASE_URL=https://api.example.com/api` (atau tanpa `/api`)
/// - `--dart-define=API_BASE_URL=https://api.example.com` (kompatibilitas lama)
class ApiConfig {
  ApiConfig._();

  static const String defaultBaseUrl = 'https://acpair.up.railway.app';
  static const String _envBaseUrl = String.fromEnvironment('BASE_URL');
  static const String _envLegacyBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );

  static bool _isLocalHost(String host) {
    final lower = host.toLowerCase();
    return lower == '127.0.0.1' ||
        lower == 'localhost' ||
        lower == '10.0.2.2';
  }

  static String _stripTrailingSlash(String value) {
    var result = value;
    while (result.endsWith('/')) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }

  static String _joinBasePath(String basePath, String targetPath) {
    if (basePath.isEmpty) return targetPath;
    if (targetPath == basePath || targetPath.startsWith('$basePath/')) {
      return targetPath;
    }
    return '$basePath$targetPath';
  }

  static String _upgradeToHttps(Uri parsed) {
    return Uri(
      scheme: 'https',
      userInfo: parsed.userInfo,
      host: parsed.host,
      port: parsed.hasPort && parsed.port != 80 ? parsed.port : null,
      path: parsed.path,
      query: parsed.hasQuery ? parsed.query : null,
      fragment: parsed.hasFragment ? parsed.fragment : null,
    ).toString();
  }

  /// Mengembalikan base URL backend (tanpa `/api`) sesuai lingkungan aktif.
  static String getBaseUrl({String? overrideBaseUrl}) {
    final rawOverride = (overrideBaseUrl ?? '').trim().isNotEmpty
        ? overrideBaseUrl!.trim()
        : (_envBaseUrl.trim().isNotEmpty
            ? _envBaseUrl.trim()
            : _envLegacyBaseUrl.trim());

    final candidate = rawOverride.isNotEmpty ? rawOverride : defaultBaseUrl;
    var normalized = _stripTrailingSlash(candidate);
    if (normalized.endsWith('/api')) {
      normalized = normalized.substring(0, normalized.length - 4);
    }
    if (normalized.startsWith('http://')) {
      final parsed = Uri.tryParse(normalized);
      if (parsed != null && !_isLocalHost(parsed.host)) {
        normalized = _upgradeToHttps(parsed);
      }
    }
    return normalized;
  }

  /// Mengembalikan base URL lengkap untuk endpoint REST API (`/api`).
  static String get apiBaseUrl => '${getBaseUrl()}/api';

  /// Menormalisasi URL absolut (`http://` maupun host lokal) atau path relatif
  /// (`/storage/...`, `storage/...`) agar mengarah ke origin HTTPS aktif di [ApiConfig].
  static String resolveUrl(String rawUrl, {String? overrideBaseUrl}) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return trimmed;

    final apiOrigin = getBaseUrl(overrideBaseUrl: overrideBaseUrl);
    final originUri = Uri.tryParse(apiOrigin);
    final cleanOriginPath =
        originUri != null ? _stripTrailingSlash(originUri.path) : '';

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final parsed = Uri.tryParse(trimmed);
      if (parsed != null) {
        if (originUri != null && _isLocalHost(parsed.host)) {
          return Uri(
            scheme: originUri.scheme,
            host: originUri.host,
            port: originUri.hasPort ? originUri.port : null,
            path: _joinBasePath(cleanOriginPath, parsed.path),
            query: parsed.hasQuery ? parsed.query : null,
          ).toString();
        }
        if (parsed.scheme == 'http') {
          return _upgradeToHttps(parsed);
        }
      }
      return trimmed;
    }

    if (trimmed.startsWith('/')) {
      if (originUri != null) {
        final joinedPath = _joinBasePath(cleanOriginPath, trimmed);
        return '${originUri.scheme}://${originUri.authority}$joinedPath';
      }
      return '$apiOrigin$trimmed';
    }

    return '$apiOrigin/$trimmed';
  }
}
