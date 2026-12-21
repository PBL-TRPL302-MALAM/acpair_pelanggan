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

    test('apiBaseUrl uses Railway production default ending with /api', () {
      expect(
        ApiConfig.apiBaseUrl,
        'https://acpair.up.railway.app/api',
      );
    });

    test('resolveUrl rewrites local hosts, http URLs, and relative paths to active origin', () {
      expect(
        ApiConfig.resolveUrl(
          'http://127.0.0.1:8000/storage/avatar.png',
        ),
        'https://acpair.up.railway.app/storage/avatar.png',
      );
      expect(
        ApiConfig.resolveUrl(
          'http://acpair.up.railway.app/storage/avatar.png',
        ),
        'https://acpair.up.railway.app/storage/avatar.png',
      );
      expect(
        ApiConfig.resolveUrl(
          '/storage/avatar.png',
        ),
        'https://acpair.up.railway.app/storage/avatar.png',
      );
      expect(
        ApiConfig.resolveUrl(
          'storage/avatar.png',
        ),
        'https://acpair.up.railway.app/storage/avatar.png',
      );
    });
  });
}
