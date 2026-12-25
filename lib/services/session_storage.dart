import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Abstraksi penyimpanan token autentikasi agar mudah di-upgrade ke
/// `flutter_secure_storage` (Keystore / Keychain) tanpa mengubah pemanggil di
/// [ApiService].
abstract class SessionTokenBackend {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> deleteToken();
}

/// Implementasi default berbasis [SharedPreferences] sebagai fallback aman
/// sebelum dependensi `flutter_secure_storage` diaktifkan pada build native.
class SharedPreferencesTokenBackend implements SessionTokenBackend {
  static const String keyToken = 'token';
  static const String keyLegacyAccessToken = 'access_token';

  const SharedPreferencesTokenBackend();

  @override
  Future<String?> readToken() async {
    final prefs = await SharedPreferences.getInstance();
    final raw =
        prefs.getString(keyToken) ?? prefs.getString(keyLegacyAccessToken);
    final clean = raw?.trim();
    return (clean != null && clean.isNotEmpty) ? clean : null;
  }

  @override
  Future<void> writeToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyToken, token);
  }

  @override
  Future<void> deleteToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyToken);
    await prefs.remove(keyLegacyAccessToken);
  }
}

/// Helper terpusat untuk manajemen penyimpanan token dan metadata sesi pengguna.
class SessionStorage {
  SessionStorage._();

  static const String keyUserId = 'user_id';
  static const String keyUserNama = 'user_nama';
  static const String keyUserNoTelepon = 'user_no_telepon';
  static const String keyUserFotoProfil = 'user_foto_profil';

  /// Memungkinkan penggantian backend penyimpanan token (mis. ke
  /// `FlutterSecureStorage` di production atau mock pada unit test).
  static SessionTokenBackend tokenBackend =
      const SharedPreferencesTokenBackend();

  @visibleForTesting
  static void resetBackend() {
    tokenBackend = const SharedPreferencesTokenBackend();
  }

  static Future<void> saveSession({
    required String token,
    required String id,
    required String nama,
    required String noTelepon,
    String? fotoProfil,
    String? role,
  }) async {
    await tokenBackend.writeToken(token);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyUserId, id);
    await prefs.setString('id', id);
    await prefs.setString(keyUserNama, nama);
    await prefs.setString(keyUserNoTelepon, noTelepon);
    await prefs.setString('role', role ?? 'pelanggan');
    if (fotoProfil != null && fotoProfil.trim().isNotEmpty) {
      await prefs.setString(keyUserFotoProfil, fotoProfil.trim());
      await prefs.setString('foto_profil', fotoProfil.trim());
    }
  }

  static Future<String?> getToken() => tokenBackend.readToken();

  static Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.get(keyUserId) ?? prefs.get('id');
    final value = raw?.toString().trim();
    return (value != null && value.isNotEmpty) ? value : null;
  }

  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyUserNama) ?? prefs.getString('nama');
  }

  static Future<String?> getUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyUserNoTelepon) ?? prefs.getString('no_telepon');
  }

  static Future<String> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('role') ?? prefs.getString('user_role');
    return (role != null && role.trim().isNotEmpty) ? role.trim() : 'pelanggan';
  }

  static Future<bool> hasActiveSession() async {
    final token = (await getToken() ?? '').trim();
    final userId = (await getUserId() ?? '').trim();
    return token.isNotEmpty && userId.isNotEmpty;
  }

  static Future<Map<String, String?>> readUserProfileFields() async {
    final prefs = await SharedPreferences.getInstance();
    final token = await getToken();
    final rawId = prefs.get(keyUserId) ?? prefs.get('id');
    final userIdStr = rawId?.toString();
    final rawFoto =
        prefs.getString(keyUserFotoProfil) ?? prefs.getString('foto_profil');
    return {
      'token': token,
      'id': userIdStr,
      'nama': prefs.getString(keyUserNama) ?? prefs.getString('nama'),
      'no_telepon':
          prefs.getString(keyUserNoTelepon) ?? prefs.getString('no_telepon'),
      'raw_foto_profil': rawFoto,
    };
  }

  static Future<void> clearSession() async {
    await tokenBackend.deleteToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyUserId);
    await prefs.remove('id');
    await prefs.remove(keyUserNama);
    await prefs.remove('nama');
    await prefs.remove(keyUserNoTelepon);
    await prefs.remove('no_telepon');
    await prefs.remove(keyUserFotoProfil);
    await prefs.remove('foto_profil');
    await prefs.remove('role');
    await prefs.remove('user_role');
  }
}
