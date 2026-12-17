import 'package:flutter_test/flutter_test.dart';
import 'package:acpair_pelanggan/config/api_config.dart';

void main() {
  group('ApiConfig (Pelanggan)', () {
    test('normalizes BASE_URL override with trailing slash or /api', () {
      expect(
        ApiConfig.getBaseUrl(overrideBaseUrl: 'https://api.acpair.id/'),
        'https://api.acpair.id',
      );
      expect(
        ApiConfig.getBaseUrl(overrideBaseUrl: 'https://api.acpair.id/api/'),
        'https://api.acpair.id',
      );
    });

    test('apiBaseUrl uses local default ending with /api', () {
      expect(
        ApiConfig.apiBaseUrl,
        anyOf('http://10.0.2.2:8000/api', 'http://127.0.0.1:8000/api'),
      );
    });

    test('resolveUrl rewrites local hosts and relative paths to active origin', () {
      expect(
        ApiConfig.resolveUrl(
          'http://127.0.0.1:8000/storage/avatar.png',
          overrideBaseUrl: 'https://api.acpair.id',
        ),
        'https://api.acpair.id/storage/avatar.png',
      );
      expect(
        ApiConfig.resolveUrl(
          '/storage/avatar.png',
          overrideBaseUrl: 'https://api.acpair.id/api',
        ),
        'https://api.acpair.id/storage/avatar.png',
      );
    });
  });
}
