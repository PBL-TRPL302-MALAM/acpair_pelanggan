import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/customer_order_model.dart';
import '../models/layanan_model.dart';
import '../models/notification_model.dart';
import '../models/temuan_tambahan_model.dart';
import '../models/unit_ac_model.dart';
import 'auth_session_manager.dart';
import 'session_storage.dart';

class QrisSetting {
  final String? qrisUrl;
  final String? updatedAt;
  final bool success;
  final String? message;

  const QrisSetting({
    this.qrisUrl,
    this.updatedAt,
    this.success = true,
    this.message,
  });

  bool get hasQris => qrisUrl != null && qrisUrl!.trim().isNotEmpty;
}

class _AuthInterceptingHttpClient extends http.BaseClient {
  final http.Client _inner;

  _AuthInterceptingHttpClient(this._inner);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _inner.send(request);
    if (response.statusCode == 401 &&
        !ApiService.isPublicAuthEndpoint(request.url)) {
      await AuthSessionManager.forceLogout();
    }
    return response;
  }

  @override
  void close() {
    _inner.close();
  }
}

class ApiService {
  static http.Client _client = _AuthInterceptingHttpClient(http.Client());

  static http.Client get client => _client;

  static set client(http.Client newClient) {
    _client = newClient is _AuthInterceptingHttpClient
        ? newClient
        : _AuthInterceptingHttpClient(newClient);
  }

  /// Mengembalikan `true` jika endpoint adalah endpoint autentikasi publik
  /// (login, register, OTP, reset PIN, atau logout) yang dikecualikan dari auto-logout 401.
  static bool isPublicAuthEndpoint(Uri url) {
    final path = url.path.toLowerCase();
    return path.endsWith('/auth/login') ||
        path.endsWith('/auth/logout') ||
        path.contains('/auth/register') ||
        path.contains('/auth/otp') ||
        path.contains('/auth/pin/reset') ||
        path.contains('/auth/reset-pin');
  }

  static const Duration _timeout = Duration(seconds: 15);

  static const String _keyUserNama = 'user_nama';
  static const String _keyUserNoTelepon = 'user_no_telepon';
  static const String _keyUserFotoProfil = 'user_foto_profil';
  static const String _keySavedLat = 'saved_lat';
  static const String _keySavedLng = 'saved_lng';
  static const String _keySavedAlamat = 'saved_alamat';

  /// Base URL dinamis melalui [ApiConfig] (mendukung `--dart-define=BASE_URL` & `--dart-define=API_BASE_URL`).
  static String get baseUrl => ApiConfig.apiBaseUrl;

  /// Notifier jumlah notifikasi yang belum dibaca agar seluruh tab tetap sinkron.
  static final ValueNotifier<int> unreadNotificationCount = ValueNotifier<int>(
    0,
  );

  static Map<String, String> _defaultHeaders({String? token}) {
    final cleanToken = token?.trim();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (cleanToken != null && cleanToken.isNotEmpty)
        'Authorization': 'Bearer $cleanToken',
    };
  }

  /// Menormalisasi nilai/URL foto profil agar selalu mengarah ke endpoint
  /// pembacaan foto profil Laravel sesuai host platform aktif.
  static String? resolveProfilePhotoUrl(dynamic rawFoto, {String? userId}) {
    if (rawFoto == null) return null;
    final trimmed = rawFoto.toString().trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return null;

    if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('/')) {
      return ApiConfig.resolveUrl(trimmed);
    }

    final cleanUserId = (userId ?? '').trim();
    if (cleanUserId.isNotEmpty) {
      final fileName = trimmed.replaceAll('\\', '/').split('/').last;
      return '$baseUrl/pelanggan/$cleanUserId/foto-profil?v=${Uri.encodeComponent(fileName)}';
    }

    return ApiConfig.resolveUrl(trimmed);
  }

  static String _appendCacheBuster(String url) {
    final parsed = Uri.tryParse(url);
    if (parsed == null) return url;
    final params = Map<String, String>.from(parsed.queryParameters);
    params['t'] = DateTime.now().millisecondsSinceEpoch.toString();
    return parsed.replace(queryParameters: params).toString();
  }

  static String _inferImageExtension({
    required Uint8List bytes,
    String? fileName,
    String? mimeType,
  }) {
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'webp';
    }
    if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
      return 'jpg';
    }

    final lowerMime = (mimeType ?? '').toLowerCase();
    if (lowerMime.contains('png')) return 'png';
    if (lowerMime.contains('webp')) return 'webp';
    if (lowerMime.contains('jpeg') || lowerMime.contains('jpg')) return 'jpg';

    final lowerName = (fileName ?? '').toLowerCase();
    if (lowerName.endsWith('.png')) return 'png';
    if (lowerName.endsWith('.webp')) return 'webp';
    return 'jpg';
  }

  /// Normalisasi nomor telepon ke format standar Indonesia (08xxxxxxxxxx)
  static String normalizePhone(String rawPhone) {
    var digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('62')) {
      digits = '0${digits.substring(2)}';
    } else if (digits.isNotEmpty && !digits.startsWith('0')) {
      digits = '0$digits';
    }
    return digits;
  }

  static Map<String, dynamic>? _tryDecodeMap(String source) {
    try {
      final decoded = jsonDecode(source);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static String _extractErrorMessage(
    Map<String, dynamic>? body,
    String fallback,
  ) {
    if (body == null) return fallback;
    if (body['errors'] is Map) {
      final errors = body['errors'] as Map;
      for (final value in errors.values) {
        if (value is List && value.isNotEmpty) {
          return value.first.toString();
        } else if (value is String && value.isNotEmpty) {
          return value;
        }
      }
    }
    final msg = body['message'];
    if (msg != null && msg.toString().trim().isNotEmpty) {
      return msg.toString().trim();
    }
    return fallback;
  }

  /// POST /auth/register/pelanggan
  static Future<Map<String, dynamic>> registerPelanggan({
    required String nama,
    required String noTelepon,
    String? email,
    required String pin,
    String role = 'pelanggan',
    String? alamatDetail,
    double? lokasiLat,
    double? lokasiLng,
    String? otp,
    String? otpVerificationToken,
  }) async {
    final uri = Uri.parse('$baseUrl/auth/register/pelanggan');
    final normalizedPhone = normalizePhone(noTelepon);

    final payload = <String, dynamic>{
      'nama': nama.trim(),
      'no_telepon': normalizedPhone,
      if (email != null && email.trim().isNotEmpty)
        'email': email.trim().toLowerCase(),
      'pin': pin.trim(),
      'role': role,
      if (alamatDetail != null && alamatDetail.trim().isNotEmpty)
        'alamat_detail': alamatDetail.trim(),
      'lokasi_lat': ?lokasiLat,
      'lokasi_lng': ?lokasiLng,
      if (otp != null && otp.trim().isNotEmpty) 'otp': otp.trim(),
      if (otpVerificationToken != null &&
          otpVerificationToken.trim().isNotEmpty) ...{
        'otp_verified_token': otpVerificationToken.trim(),
        'otp_verification_token': otpVerificationToken.trim(),
        'verification_token': otpVerificationToken.trim(),
      },
    };

    try {
      final response = await client
          .post(
            uri,
            headers: _defaultHeaders(),
            body: jsonEncode(payload),
          )
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body?['success'] == true);

      if (isSuccess) {
        return {
          'success': true,
          'message': (body?['message'] ?? 'Registrasi berhasil! Silakan masuk.')
              .toString(),
          'data': body?['data'] ?? body?['user'],
        };
      }

      final regErrorMsg = _extractErrorMessage(
        body,
        response.body.trim().isNotEmpty
            ? response.body.trim()
            : 'Registrasi gagal (HTTP ${response.statusCode}).',
      );
      return {
        'success': false,
        'statusCode': response.statusCode,
        'message': '[HTTP ${response.statusCode}] $regErrorMsg',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Koneksi ke server timeout. Pastikan backend Laravel aktif.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
      };
    }
  }

  static int? _parseNonNegativeInt(dynamic value) {
    if (value == null) return null;
    final parsed = value is int
        ? value
        : (value is num ? value.toInt() : int.tryParse(value.toString().trim()));
    return (parsed != null && parsed >= 0) ? parsed : null;
  }

  static Map<String, dynamic> _extractOtpSecurityMeta(
    http.Response response,
    Map<String, dynamic>? body,
  ) {
    final dynamic rawData = body?['data'];
    final Map<String, dynamic>? dataMap =
        rawData is Map<String, dynamic> ? rawData : body;

    final int? ttlSeconds = _parseNonNegativeInt(
      dataMap?['ttl_seconds'] ??
          dataMap?['expires_in'] ??
          dataMap?['ttl'] ??
          body?['ttl_seconds'] ??
          body?['expires_in'],
    );
    final int? retryAfterHeader = _parseNonNegativeInt(
      response.headers['retry-after'],
    );
    final int? cooldownSeconds = _parseNonNegativeInt(
          dataMap?['cooldown_seconds'] ??
              dataMap?['retry_after'] ??
              body?['cooldown_seconds'] ??
              body?['retry_after'],
        ) ??
        retryAfterHeader;

    final int? remainingAttempts = _parseNonNegativeInt(
      dataMap?['remaining_attempts'] ??
          dataMap?['sisa_percobaan'] ??
          dataMap?['attempts_left'] ??
          body?['remaining_attempts'] ??
          body?['sisa_percobaan'] ??
          body?['attempts_left'],
    );

    final int? lockSeconds = _parseNonNegativeInt(
      dataMap?['lock_seconds'] ??
          dataMap?['locked_seconds'] ??
          dataMap?['lock_remaining_seconds'] ??
          body?['lock_seconds'] ??
          body?['locked_seconds'],
    );

    final bool isLocked = response.statusCode == 423 ||
        dataMap?['is_locked'] == true ||
        body?['is_locked'] == true ||
        (lockSeconds != null && lockSeconds > 0);

    return {
      'ttl_seconds': ttlSeconds,
      'cooldown_seconds': cooldownSeconds,
      'remaining_attempts': remainingAttempts,
      'lock_seconds': lockSeconds ?? (isLocked ? cooldownSeconds : null),
      'is_locked': isLocked,
      'expires_at': (dataMap?['expires_at'] ?? body?['expires_at'])?.toString(),
    };
  }

  /// POST /auth/otp/send
  static Future<Map<String, dynamic>> sendOtp({
    String noTelepon = '',
    String? email,
    String purpose = 'register',
    String role = 'pelanggan',
  }) async {
    final uri = Uri.parse('$baseUrl/auth/otp/send');
    final normalizedPhone =
        noTelepon.trim().isNotEmpty ? normalizePhone(noTelepon) : '';
    final normalizedEmail = (email ?? '').trim().toLowerCase();
    final payload = <String, dynamic>{
      if (normalizedPhone.isNotEmpty) 'no_telepon': normalizedPhone,
      if (normalizedEmail.isNotEmpty) 'email': normalizedEmail,
      'purpose': purpose,
      'role': role,
    };

    try {
      final response = await client
          .post(uri, headers: _defaultHeaders(), body: jsonEncode(payload))
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      final meta = _extractOtpSecurityMeta(response, body);
      final int? ttlSeconds = meta['ttl_seconds'] as int?;
      final int? cooldownSeconds = meta['cooldown_seconds'] as int?;
      final int? lockSeconds = meta['lock_seconds'] as int?;
      final bool isLocked = meta['is_locked'] == true;

      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body == null || body['success'] != false);

      if (isSuccess) {
        return {
          'success': true,
          'message': (body?['message'] ?? 'Kode OTP berhasil dikirim.')
              .toString(),
          'ttl_seconds': ttlSeconds ?? cooldownSeconds ?? 60,
          'cooldown_seconds': cooldownSeconds ?? ttlSeconds ?? 60,
          'expires_at': meta['expires_at'],
        };
      }

      var msg = _extractErrorMessage(
        body,
        isLocked
            ? 'Permintaan OTP dikunci sementara. Silakan coba lagi nanti.'
            : 'Gagal mengirim kode OTP (HTTP ${response.statusCode}).',
      );
      if (isLocked &&
          lockSeconds != null &&
          lockSeconds > 0 &&
          !msg.toLowerCase().contains('detik')) {
        msg = '$msg ($lockSeconds detik)';
      } else if (!isLocked &&
          cooldownSeconds != null &&
          cooldownSeconds > 0 &&
          !msg.toLowerCase().contains('detik')) {
        msg = '$msg Tunggu $cooldownSeconds detik.';
      }

      return {
        'success': false,
        'statusCode': response.statusCode,
        'message': msg,
        if (cooldownSeconds != null || ttlSeconds != null)
          'cooldown_seconds': cooldownSeconds ?? ttlSeconds,
        if (isLocked) 'is_locked': true,
        if (lockSeconds != null) 'lock_seconds': lockSeconds,
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Waktu koneksi habis saat mengirim kode OTP.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server untuk mengirim OTP.',
      };
    }
  }

  /// POST /auth/otp/verify
  static Future<Map<String, dynamic>> verifyOtp({
    String noTelepon = '',
    String? email,
    required String otp,
    String purpose = 'register',
    String role = 'pelanggan',
  }) async {
    final uri = Uri.parse('$baseUrl/auth/otp/verify');
    final normalizedPhone =
        noTelepon.trim().isNotEmpty ? normalizePhone(noTelepon) : '';
    final normalizedEmail = (email ?? '').trim().toLowerCase();
    final payload = <String, dynamic>{
      if (normalizedPhone.isNotEmpty) 'no_telepon': normalizedPhone,
      if (normalizedEmail.isNotEmpty) 'email': normalizedEmail,
      'otp': otp.trim(),
      'purpose': purpose,
      'role': role,
    };

    try {
      final response = await client
          .post(uri, headers: _defaultHeaders(), body: jsonEncode(payload))
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      final meta = _extractOtpSecurityMeta(response, body);
      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body == null || body['success'] != false);

      if (isSuccess) {
        final dynamic rawData = body?['data'];
        final Map<String, dynamic>? dataMap =
            rawData is Map<String, dynamic> ? rawData : body;
        final rawToken = (dataMap?['otp_verified_token'] ??
                body?['otp_verified_token'] ??
                dataMap?['otp_verification_token'] ??
                dataMap?['verification_token'] ??
                dataMap?['otp_token'] ??
                dataMap?['token'] ??
                body?['otp_verification_token'] ??
                body?['verification_token'] ??
                body?['otp_token'])
            ?.toString()
            .trim();
        return {
          'success': true,
          'message': (body?['message'] ?? 'Verifikasi OTP berhasil.')
              .toString(),
          'data': body?['data'],
          if (rawToken != null && rawToken.isNotEmpty) ...{
            'otp_verified_token': rawToken,
            'verification_token': rawToken,
          },
        };
      }

      final int? remainingAttempts = meta['remaining_attempts'] as int?;
      final int? lockSeconds = meta['lock_seconds'] as int?;
      final bool isLocked = meta['is_locked'] == true;

      var msg = _extractErrorMessage(
        body,
        response.body.trim().isNotEmpty
            ? response.body.trim()
            : 'HTTP ${response.statusCode}',
      );

      if (isLocked &&
          lockSeconds != null &&
          lockSeconds > 0 &&
          !msg.toLowerCase().contains('detik')) {
        msg = '$msg Coba lagi dalam $lockSeconds detik.';
      } else if (!isLocked &&
          remainingAttempts != null &&
          !msg.toLowerCase().contains('percobaan')) {
        msg = '$msg (Sisa percobaan: $remainingAttempts kali)';
      }

      return {
        'success': false,
        'statusCode': response.statusCode,
        'message': '[HTTP ${response.statusCode}] $msg',
        if (remainingAttempts != null) 'remaining_attempts': remainingAttempts,
        if (isLocked) 'is_locked': true,
        if (lockSeconds != null) 'lock_seconds': lockSeconds,
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Waktu koneksi habis saat memverifikasi OTP.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server untuk verifikasi OTP.',
      };
    }
  }

  /// POST /auth/pin/reset
  static Future<Map<String, dynamic>> resetPin({
    String noTelepon = '',
    required String email,
    required String otp,
    String? otpVerifiedToken,
    required String newPin,
    required String newPinConfirmation,
    String role = 'pelanggan',
    String purpose = 'reset_pin',
  }) async {
    final uri = Uri.parse('$baseUrl/auth/pin/reset');
    final normalizedPhone =
        noTelepon.trim().isNotEmpty ? normalizePhone(noTelepon) : '';
    final normalizedEmail = email.trim().toLowerCase();
    final cleanToken = (otpVerifiedToken ?? '').trim();
    final payload = <String, dynamic>{
      if (normalizedPhone.isNotEmpty) 'no_telepon': normalizedPhone,
      if (normalizedEmail.isNotEmpty) 'email': normalizedEmail,
      'otp': otp.trim(),
      'pin': newPin.trim(),
      'pin_baru': newPin.trim(),
      'pin_confirmation': newPinConfirmation.trim(),
      'pin_baru_confirmation': newPinConfirmation.trim(),
      'role': role,
      'purpose': purpose,
      if (cleanToken.isNotEmpty) ...{
        'otp_verified_token': cleanToken,
        'otp_verification_token': cleanToken,
        'verification_token': cleanToken,
      },
    };

    try {
      final response = await client
          .post(uri, headers: _defaultHeaders(), body: jsonEncode(payload))
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body == null || body['success'] != false);

      if (isSuccess) {
        return {
          'success': true,
          'message': (body?['message'] ?? 'PIN berhasil diperbarui. Silakan masuk.')
              .toString(),
        };
      }

      final resetMsg = _extractErrorMessage(
        body,
        response.body.trim().isNotEmpty
            ? response.body.trim()
            : 'Gagal memperbarui PIN.',
      );
      return {
        'success': false,
        'statusCode': response.statusCode,
        'message': '[HTTP ${response.statusCode}] $resetMsg',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Waktu koneksi habis saat memperbarui PIN.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server untuk memperbarui PIN.',
      };
    }
  }

  /// POST /auth/login
  static Future<Map<String, dynamic>> login({
    required String noTelepon,
    required String pin,
  }) async {
    final uri = Uri.parse('$baseUrl/auth/login');
    final normalizedPhone = normalizePhone(noTelepon);

    try {
      final response = await client
          .post(
            uri,
            headers: _defaultHeaders(),
            body: jsonEncode({
              'no_telepon': normalizedPhone,
              'pin': pin.trim(),
              'role': 'pelanggan',
            }),
          )
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body?['success'] == true);

      if (isSuccess && body != null) {
        final dynamic nestedData = body['data'];
        final Map<String, dynamic>? dataMap =
            nestedData is Map<String, dynamic> ? nestedData : null;

        final String token = (body['token'] ??
                body['access_token'] ??
                dataMap?['token'] ??
                dataMap?['access_token'] ??
                '')
            .toString();

        final dynamic rawUser =
            body['user'] ?? dataMap?['user'] ?? dataMap?['pelanggan'] ?? dataMap;
        final Map<String, dynamic> userMap =
            rawUser is Map<String, dynamic> ? rawUser : {};

        final String userId = (userMap['id'] ?? '').toString();
        final String userNama =
            (userMap['nama'] ?? userMap['name'] ?? 'Pelanggan').toString();
        final String userPhone =
            (userMap['no_telepon'] ?? userMap['phone'] ?? normalizedPhone)
                .toString();
        final String? userFoto = resolveProfilePhotoUrl(
          userMap['foto_profil_url'] ?? userMap['foto_profil'],
          userId: userId,
        );

        await saveSession(
          token: token,
          id: userId,
          nama: userNama,
          noTelepon: userPhone,
          fotoProfil: userFoto,
        );

        final String? alamatDetail = userMap['alamat_detail']?.toString();
        final double? lokasiLat = _parseDouble(userMap['lokasi_lat']);
        final double? lokasiLng = _parseDouble(userMap['lokasi_lng']);
        if ((alamatDetail != null && alamatDetail.trim().isNotEmpty) ||
            lokasiLat != null ||
            lokasiLng != null) {
          await saveLocationData(
            alamat: alamatDetail,
            lat: lokasiLat,
            lng: lokasiLng,
          );
        }

        return {
          'success': true,
          'message': (body['message'] ?? 'Berhasil masuk!').toString(),
          'token': token,
          'user': {
            'id': userId,
            'nama': userNama,
            'no_telepon': userPhone,
          },
        };
      }

      return {
        'success': false,
        'statusCode': response.statusCode,
        'code': body?['code']?.toString(),
        'message': _extractErrorMessage(
          body,
          'Login gagal (HTTP ${response.statusCode}).',
        ),
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Koneksi ke server timeout. Pastikan backend Laravel aktif.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
      };
    }
  }

  /// GET /layanan
  static Future<List<LayananModel>> getLayanan() async {
    final uri = Uri.parse('$baseUrl/layanan');
    final token = await getToken();

    try {
      final response = await client
          .get(uri, headers: _defaultHeaders(token: token))
          .timeout(_timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final body = _tryDecodeMap(response.body);
        throw Exception(
          _extractErrorMessage(
            body,
            'Gagal memuat katalog layanan (HTTP ${response.statusCode}).',
          ),
        );
      }

      final decoded = jsonDecode(response.body);
      List<dynamic> rawList;

      if (decoded is List) {
        rawList = decoded;
      } else if (decoded is Map<String, dynamic>) {
        if (decoded['success'] == false) {
          throw Exception(
            _extractErrorMessage(decoded, 'Gagal memuat katalog layanan.'),
          );
        }
        final dynamic data = decoded['data'] ?? decoded['layanan'];
        if (data is List) {
          rawList = data;
        } else if (data is Map<String, dynamic> && data['data'] is List) {
          rawList = data['data'] as List;
        } else {
          rawList = const [];
        }
      } else {
        rawList = const [];
      }

      return rawList
          .whereType<Map<String, dynamic>>()
          .map(LayananModel.fromJson)
          .toList();
    } on TimeoutException {
      throw Exception(
        'Waktu koneksi habis saat memuat layanan. Pastikan server aktif.',
      );
    } catch (e) {
      if (e is Exception) {
        final text = e.toString().replaceFirst('Exception: ', '');
        if (text.contains('Gagal memuat') || text.contains('Waktu koneksi')) {
          rethrow;
        }
      }
      throw Exception(
        'Tidak dapat terhubung ke server untuk memuat layanan.',
      );
    }
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim());
  }

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim()) ?? fallback;
  }

  /// GET /pelanggan/{id}/profil
  static Future<Map<String, dynamic>> getPelangganProfil(String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) {
      return {
        'success': false,
        'message': 'ID pelanggan tidak ditemukan. Silakan login kembali.',
      };
    }

    final uri = Uri.parse('$baseUrl/pelanggan/$cleanId/profil');
    final token = await getToken();

    try {
      final response = await client
          .get(uri, headers: _defaultHeaders(token: token))
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body != null && body['success'] != false);

      if (isSuccess) {
        final dynamic rawData = body['data'];
        final Map<String, dynamic> dataMap =
            rawData is Map<String, dynamic> ? rawData : body;

        final dynamic rawPelanggan =
            dataMap['pelanggan'] ?? dataMap['user'] ?? body['pelanggan'];
        final Map<String, dynamic> userMap =
            rawPelanggan is Map<String, dynamic> ? rawPelanggan : dataMap;

        final dynamic rawStats = dataMap['statistik'] ?? dataMap['stats'];
        final Map<String, dynamic>? statsMap =
            rawStats is Map<String, dynamic> ? rawStats : null;

        final String resolvedUserId = (userMap['id'] ?? cleanId).toString();
        final String nama =
            (userMap['nama'] ?? dataMap['nama'] ?? '').toString().trim();
        final String noTelepon =
            (userMap['no_telepon'] ?? dataMap['no_telepon'] ?? '')
                .toString()
                .trim();
        final String? fotoProfil = resolveProfilePhotoUrl(
          userMap['foto_profil_url'] ??
              dataMap['foto_profil_url'] ??
              userMap['foto_profil'] ??
              dataMap['foto_profil'],
          userId: resolvedUserId,
        );
        final String alamatDetail =
            (userMap['alamat_detail'] ?? dataMap['alamat_detail'] ?? '')
                .toString()
                .trim();
        final double? lokasiLat = _parseDouble(
          userMap['lokasi_lat'] ?? dataMap['lokasi_lat'],
        );
        final double? lokasiLng = _parseDouble(
          userMap['lokasi_lng'] ?? dataMap['lokasi_lng'],
        );
        final int totalUnitAc = _parseInt(
          dataMap['total_unit_ac'] ??
              userMap['total_unit_ac'] ??
              statsMap?['total_unit_ac'] ??
              body['total_unit_ac'],
        );
        final int totalServisSelesai = _parseInt(
          dataMap['total_servis_selesai'] ??
              userMap['total_servis_selesai'] ??
              statsMap?['total_servis_selesai'] ??
              body['total_servis_selesai'],
        );

        final prefs = await SharedPreferences.getInstance();
        if (nama.isNotEmpty) {
          await prefs.setString(_keyUserNama, nama);
        }
        if (noTelepon.isNotEmpty) {
          await prefs.setString(_keyUserNoTelepon, noTelepon);
        }
        if (fotoProfil != null && fotoProfil.isNotEmpty) {
          await prefs.setString(_keyUserFotoProfil, fotoProfil);
          await prefs.setString('foto_profil', fotoProfil);
        } else {
          await prefs.remove(_keyUserFotoProfil);
          await prefs.remove('foto_profil');
        }
        await saveLocationData(
          alamat: alamatDetail.isNotEmpty ? alamatDetail : null,
          lat: lokasiLat,
          lng: lokasiLng,
        );

        return {
          'success': true,
          'data': {
            'id': resolvedUserId,
            'nama': nama,
            'no_telepon': noTelepon,
            'foto_profil': fotoProfil,
            'alamat_detail': alamatDetail,
            'lokasi_lat': lokasiLat,
            'lokasi_lng': lokasiLng,
            'total_unit_ac': totalUnitAc,
            'total_servis_selesai': totalServisSelesai,
          },
        };
      }

      return {
        'success': false,
        'message': _extractErrorMessage(
          body,
          'Gagal memuat profil pelanggan (HTTP ${response.statusCode}).',
        ),
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Koneksi ke server timeout saat memuat profil.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server untuk memuat profil.',
      };
    }
  }

  /// PUT /pelanggan/{id}/profil
  static Future<Map<String, dynamic>> updatePelangganProfil({
    required String id,
    String? nama,
    String? noTelepon,
    String? alamatDetail,
    double? lokasiLat,
    double? lokasiLng,
  }) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) {
      return {
        'success': false,
        'message': 'ID pelanggan tidak ditemukan. Silakan login kembali.',
      };
    }

    final uri = Uri.parse('$baseUrl/pelanggan/$cleanId/profil');
    final token = await getToken();
    final trimmedPhone = noTelepon?.trim() ?? '';
    final normalizedPhone =
        trimmedPhone.isNotEmpty ? normalizePhone(trimmedPhone) : null;

    final payload = <String, dynamic>{
      if (nama != null && nama.trim().isNotEmpty) 'nama': nama.trim(),
      if (normalizedPhone != null && normalizedPhone.isNotEmpty)
        'no_telepon': normalizedPhone,
      if (alamatDetail != null) 'alamat_detail': alamatDetail.trim(),
      'lokasi_lat': ?lokasiLat,
      'lokasi_lng': ?lokasiLng,
    };

    try {
      final response = await client
          .put(
            uri,
            headers: _defaultHeaders(token: token),
            body: jsonEncode(payload),
          )
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body == null || body['success'] != false);

      if (isSuccess) {
        final dynamic rawData = body?['data'];
        final Map<String, dynamic>? dataMap =
            rawData is Map<String, dynamic> ? rawData : null;

        final String? updatedNama =
            (dataMap?['nama'] ?? nama)?.toString().trim();
        final String? updatedNoTelepon =
            (dataMap?['no_telepon'] ?? normalizedPhone)?.toString().trim();
        final String? updatedAlamat =
            (dataMap?['alamat_detail'] ?? alamatDetail)?.toString().trim();
        final double? updatedLat =
            _parseDouble(dataMap?['lokasi_lat']) ?? lokasiLat;
        final double? updatedLng =
            _parseDouble(dataMap?['lokasi_lng']) ?? lokasiLng;

        final prefs = await SharedPreferences.getInstance();
        if (updatedNama != null && updatedNama.isNotEmpty) {
          await prefs.setString(_keyUserNama, updatedNama);
        }
        if (updatedNoTelepon != null && updatedNoTelepon.isNotEmpty) {
          await prefs.setString(_keyUserNoTelepon, updatedNoTelepon);
          await prefs.setString('no_telepon', updatedNoTelepon);
        }
        if (updatedAlamat != null || updatedLat != null || updatedLng != null) {
          await saveLocationData(
            alamat: updatedAlamat,
            lat: updatedLat,
            lng: updatedLng,
          );
        }

        return {
          'success': true,
          'message': (body?['message'] ?? 'Profil berhasil diperbarui!')
              .toString(),
          'data': {
            'nama': ?updatedNama,
            'no_telepon': ?updatedNoTelepon,
            'alamat_detail': ?updatedAlamat,
            'lokasi_lat': ?updatedLat,
            'lokasi_lng': ?updatedLng,
          },
        };
      }

      return {
        'success': false,
        'message': _extractErrorMessage(
          body,
          'Gagal memperbarui profil (HTTP ${response.statusCode}).',
        ),
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Koneksi ke server timeout saat menyimpan perubahan.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server untuk menyimpan perubahan.',
      };
    }
  }

  /// POST /pelanggan/{id}/ubah-pin
  static Future<Map<String, dynamic>> ubahPinPelanggan({
    required String id,
    required String pinLama,
    required String pinBaru,
  }) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) {
      return {
        'success': false,
        'message': 'ID pelanggan tidak ditemukan. Silakan login kembali.',
      };
    }

    final uri = Uri.parse('$baseUrl/pelanggan/$cleanId/ubah-pin');
    final token = await getToken();

    final payload = <String, dynamic>{
      'pin_lama': pinLama.trim(),
      'pin_baru': pinBaru.trim(),
    };

    try {
      final response = await client
          .post(
            uri,
            headers: _defaultHeaders(token: token),
            body: jsonEncode(payload),
          )
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body == null || body['success'] != false);

      if (isSuccess) {
        return {
          'success': true,
          'message': (body?['message'] ?? 'PIN keamanan berhasil diperbarui!')
              .toString(),
        };
      }

      return {
        'success': false,
        'message': _extractErrorMessage(
          body,
          'Gagal mengubah PIN (HTTP ${response.statusCode}).',
        ),
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Koneksi ke server timeout saat mengubah PIN.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server untuk mengubah PIN.',
      };
    }
  }

  /// POST /pelanggan/{id}/foto-profil
  static Future<Map<String, dynamic>> uploadPelangganFotoProfil({
    required String id,
    required Uint8List bytes,
    String fileName = 'foto_profil.jpg',
    String? mimeType,
  }) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) {
      return {
        'success': false,
        'message': 'ID pelanggan tidak ditemukan. Silakan login kembali.',
      };
    }

    if (bytes.isEmpty) {
      return {
        'success': false,
        'message': 'File foto kosong atau tidak dapat dibaca.',
      };
    }

    if (bytes.length > 5 * 1024 * 1024) {
      return {
        'success': false,
        'message': 'Ukuran foto profil maksimal 5 MB.',
      };
    }

    final uri = Uri.parse('$baseUrl/pelanggan/$cleanId/foto-profil');
    final token = await getToken();

    final detectedExt = _inferImageExtension(
      bytes: bytes,
      fileName: fileName,
      mimeType: mimeType,
    );
    final mediaSubtype = detectedExt == 'jpg' ? 'jpeg' : detectedExt;
    final cleanedName = fileName.trim().replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'),
      '_',
    );
    final baseWithoutExt = cleanedName.isEmpty
        ? 'foto_profil'
        : cleanedName.replaceFirst(RegExp(r'\.[a-zA-Z0-9]+$'), '');
    final safeFileName =
        '${baseWithoutExt.isEmpty ? 'foto_profil' : baseWithoutExt}.$detectedExt';

    try {
      final request = http.MultipartRequest('POST', uri)
        ..headers['Accept'] = 'application/json';
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      request.files.add(
        http.MultipartFile.fromBytes(
          'foto_profil',
          bytes,
          filename: safeFileName,
          contentType: MediaType('image', mediaSubtype),
        ),
      );

      final streamedResponse = await client.send(request).timeout(_timeout);
      final response = await http.Response.fromStream(streamedResponse);
      final body = _tryDecodeMap(response.body);
      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body != null && body['success'] != false);

      if (isSuccess) {
        final dynamic rawData = body['data'];
        final Map<String, dynamic> dataMap =
            rawData is Map<String, dynamic> ? rawData : body;

        final rawFoto =
            dataMap['foto_profil_url'] ??
            dataMap['foto_profil'] ??
            dataMap['foto_profil_path'] ??
            body['foto_profil_url'] ??
            body['foto_profil'];

        final String baseResolvedUrl =
            resolveProfilePhotoUrl(rawFoto, userId: cleanId) ??
            '$baseUrl/pelanggan/$cleanId/foto-profil';
        final String resolvedUrl = _appendCacheBuster(baseResolvedUrl);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_keyUserFotoProfil, resolvedUrl);
        await prefs.setString('foto_profil', resolvedUrl);

        return {
          'success': true,
          'message': (body['message'] ?? 'Foto profil berhasil diperbarui!')
              .toString(),
          'foto_profil': resolvedUrl,
          'data': {
            ...dataMap,
            'foto_profil': resolvedUrl,
          },
        };
      }

      return {
        'success': false,
        'message': _extractErrorMessage(
          body,
          'Gagal mengunggah foto profil (HTTP ${response.statusCode}).',
        ),
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Koneksi ke server timeout saat mengunggah foto profil.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server saat mengunggah foto profil.',
      };
    }
  }

  /// GET /pelanggan/{id}/unit-ac
  static Future<List<UnitAcModel>> getUnitAc(String pelangganId) async {
    final cleanId = pelangganId.trim();
    if (cleanId.isEmpty) {
      return const [];
    }

    final uri = Uri.parse('$baseUrl/pelanggan/$cleanId/unit-ac');
    final token = await getToken();

    try {
      final response = await client
          .get(uri, headers: _defaultHeaders(token: token))
          .timeout(_timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final body = _tryDecodeMap(response.body);
        throw Exception(
          _extractErrorMessage(
            body,
            'Gagal memuat daftar unit AC (HTTP ${response.statusCode}).',
          ),
        );
      }

      final decoded = jsonDecode(response.body);
      List<dynamic> rawList;
      if (decoded is List) {
        rawList = decoded;
      } else if (decoded is Map<String, dynamic>) {
        if (decoded['success'] == false) {
          throw Exception(
            _extractErrorMessage(decoded, 'Gagal memuat daftar unit AC.'),
          );
        }
        final dynamic data = decoded['data'];
        rawList = data is List ? data : const [];
      } else {
        rawList = const [];
      }

      return rawList
          .whereType<Map<String, dynamic>>()
          .map(UnitAcModel.fromJson)
          .toList();
    } on TimeoutException {
      throw Exception(
        'Waktu koneksi habis saat memuat unit AC. Pastikan server aktif.',
      );
    } catch (e) {
      if (e is Exception) {
        final text = e.toString().replaceFirst('Exception: ', '');
        if (text.contains('Gagal memuat') || text.contains('Waktu koneksi')) {
          rethrow;
        }
      }
      throw Exception('Tidak dapat terhubung ke server untuk memuat unit AC.');
    }
  }

  /// POST /pelanggan/{id}/unit-ac
  static Future<Map<String, dynamic>> createUnitAc({
    required String pelangganId,
    required String jenisAc,
    required String merek,
    required String kapasitasPk,
    String? catatan,
  }) async {
    final cleanId = pelangganId.trim();
    if (cleanId.isEmpty) {
      return {
        'success': false,
        'message': 'ID pelanggan tidak ditemukan. Silakan masuk kembali.',
      };
    }

    final uri = Uri.parse('$baseUrl/pelanggan/$cleanId/unit-ac');
    final token = await getToken();
    final trimmedCatatan = catatan?.trim();

    final payload = <String, dynamic>{
      'jenis_ac': jenisAc.trim(),
      'merek': merek.trim(),
      'kapasitas_pk': kapasitasPk.trim(),
      'catatan': (trimmedCatatan != null && trimmedCatatan.isNotEmpty)
          ? trimmedCatatan
          : null,
    };

    try {
      final response = await client
          .post(
            uri,
            headers: _defaultHeaders(token: token),
            body: jsonEncode(payload),
          )
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body == null || body['success'] != false);

      if (isSuccess) {
        final dynamic rawData = body?['data'];
        final UnitAcModel? unit = rawData is Map<String, dynamic>
            ? UnitAcModel.fromJson(rawData)
            : null;
        return {
          'success': true,
          'message': (body?['message'] ?? 'Unit AC berhasil ditambahkan!')
              .toString(),
          'data': unit,
        };
      }

      return {
        'success': false,
        'message': _extractErrorMessage(
          body,
          'Gagal menambahkan unit AC (HTTP ${response.statusCode}).',
        ),
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Koneksi ke server timeout saat menyimpan unit AC.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server untuk menyimpan unit AC.',
      };
    }
  }

  /// POST /orders
  static Future<Map<String, dynamic>> createOrder({
    required int pelangganId,
    required int layananId,
    int? unitAcId,
    required double lokasiLat,
    required double lokasiLng,
    required String alamatDetail,
    required String jadwal,
    String? metodePembayaran,
  }) async {
    final uri = Uri.parse('$baseUrl/orders');
    final token = await getToken();
    final trimmedMetode = metodePembayaran?.trim();

    final payload = <String, dynamic>{
      'pelanggan_id': pelangganId,
      'layanan_id': layananId,
      'unit_ac_id': unitAcId,
      'lokasi_lat': lokasiLat,
      'lokasi_lng': lokasiLng,
      'alamat_detail': alamatDetail.trim(),
      'jadwal': jadwal.trim(),
      'metode_pembayaran': (trimmedMetode != null && trimmedMetode.isNotEmpty)
          ? trimmedMetode
          : null,
    };

    try {
      final response = await client
          .post(
            uri,
            headers: _defaultHeaders(token: token),
            body: jsonEncode(payload),
          )
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body == null || body['success'] != false);

      if (isSuccess) {
        final dynamic rawData = body?['data'];
        final CustomerOrderModel? order = rawData is Map<String, dynamic>
            ? CustomerOrderModel.fromJson(rawData)
            : null;
        return {
          'success': true,
          'message': (body?['message'] ?? 'Pesanan berhasil dibuat').toString(),
          'broadcast': body?['broadcast'],
          'data': order,
        };
      }

      return {
        'success': false,
        'message': _extractErrorMessage(
          body,
          'Gagal membuat pesanan (HTTP ${response.statusCode}).',
        ),
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Koneksi ke server timeout saat membuat pesanan.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server untuk membuat pesanan.',
      };
    }
  }

  /// GET /pelanggan/{id}/orders
  static Future<List<CustomerOrderModel>> getPelangganOrders(
    String pelangganId,
  ) async {
    final cleanId = pelangganId.trim();
    if (cleanId.isEmpty) {
      return const [];
    }

    final uri = Uri.parse('$baseUrl/pelanggan/$cleanId/orders');
    final token = await getToken();

    try {
      final response = await client
          .get(uri, headers: _defaultHeaders(token: token))
          .timeout(_timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final body = _tryDecodeMap(response.body);
        throw Exception(
          _extractErrorMessage(
            body,
            'Gagal memuat riwayat pesanan (HTTP ${response.statusCode}).',
          ),
        );
      }

      final decoded = jsonDecode(response.body);
      List<dynamic> rawList;
      if (decoded is List) {
        rawList = decoded;
      } else if (decoded is Map<String, dynamic>) {
        if (decoded['success'] == false) {
          throw Exception(
            _extractErrorMessage(decoded, 'Gagal memuat riwayat pesanan.'),
          );
        }
        final dynamic data = decoded['data'];
        rawList = data is List ? data : const [];
      } else {
        rawList = const [];
      }

      return rawList
          .whereType<Map<String, dynamic>>()
          .map(CustomerOrderModel.fromJson)
          .toList();
    } on TimeoutException {
      throw Exception(
        'Waktu koneksi habis saat memuat pesanan. Pastikan server aktif.',
      );
    } catch (e) {
      if (e is Exception) {
        final text = e.toString().replaceFirst('Exception: ', '');
        if (text.contains('Gagal memuat') || text.contains('Waktu koneksi')) {
          rethrow;
        }
      }
      throw Exception('Tidak dapat terhubung ke server untuk memuat pesanan.');
    }
  }

  static double? _tryParseDouble(dynamic value) {
    if (value == null) return null;
    double? parsed;
    if (value is num) {
      parsed = value.toDouble();
    } else {
      parsed = double.tryParse(value.toString().replaceAll(',', '').trim());
    }
    if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
    return parsed;
  }

  /// GET /orders/{id}/tracking
  static Future<Map<String, dynamic>> getOrderTracking(int orderId) async {
    if (orderId <= 0) {
      return {
        'success': false,
        'message': 'ID pesanan tidak valid.',
      };
    }

    final uri = Uri.parse('$baseUrl/orders/$orderId/tracking');
    final token = await getToken();

    try {
      final response = await client
          .get(uri, headers: _defaultHeaders(token: token))
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body != null && body['success'] != false);

      if (isSuccess) {
        final dynamic rawData = body['data'];
        final Map<String, dynamic> dataMap =
            rawData is Map<String, dynamic> ? rawData : body;

        return {
          'success': true,
          'order_id': _parseInt(dataMap['order_id'], fallback: orderId),
          'status': dataMap['status']?.toString().trim(),
          'nama_teknisi': dataMap['nama_teknisi']?.toString().trim(),
          'teknisi_lat': _tryParseDouble(
            dataMap['teknisi_lat'] ?? dataMap['latitude'],
          ),
          'teknisi_lng': _tryParseDouble(
            dataMap['teknisi_lng'] ?? dataMap['longitude'],
          ),
          'pelanggan_lat': _tryParseDouble(
            dataMap['pelanggan_lat'] ?? dataMap['lokasi_lat'],
          ),
          'pelanggan_lng': _tryParseDouble(
            dataMap['pelanggan_lng'] ?? dataMap['lokasi_lng'],
          ),
          'jarak_km': _tryParseDouble(dataMap['jarak_km']),
          'estimasi_eta': dataMap['estimasi_eta']?.toString().trim(),
          'updated_at': dataMap['updated_at']?.toString().trim(),
        };
      }

      return {
        'success': false,
        'message': _extractErrorMessage(
          body,
          'Gagal memuat lokasi teknisi (HTTP ${response.statusCode}).',
        ),
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Waktu koneksi habis saat memuat lokasi teknisi.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server untuk melacak lokasi.',
      };
    }
  }

  /// Mengambil rute jalur jalan dari OSRM public API.
  /// Mengembalikan `points` (`List<LatLng>`), `distance_km` (`double?`), dan
  /// `duration_minutes` (`int?`), atau `null` jika request gagal/timeout.
  static Future<Map<String, dynamic>?> getOsrmRoute({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
  }) async {
    final uri = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '$originLng,$originLat;$destLng,$destLat'
      '?overview=full&geometries=geojson',
    );

    try {
      final response = await client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 8));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final body = _tryDecodeMap(response.body);
      if (body == null || body['code']?.toString() != 'Ok') {
        return null;
      }

      final routes = body['routes'];
      if (routes is! List || routes.isEmpty) return null;

      final firstRoute = routes.first;
      if (firstRoute is! Map) return null;

      final geometry = firstRoute['geometry'];
      if (geometry is! Map) return null;

      final rawCoords = geometry['coordinates'];
      if (rawCoords is! List) return null;

      final points = <LatLng>[];
      for (final item in rawCoords) {
        if (item is! List || item.length < 2) continue;
        final lng = _tryParseDouble(item[0]);
        final lat = _tryParseDouble(item[1]);
        if (lat == null || lng == null) continue;
        if (lat < -90 || lat > 90 || lng < -180 || lng > 180) continue;
        points.add(LatLng(lat, lng));
      }

      if (points.length < 2) return null;

      final distanceMeters = _tryParseDouble(firstRoute['distance']);
      final durationSeconds = _tryParseDouble(firstRoute['duration']);

      final double? distanceKm =
          (distanceMeters != null && distanceMeters >= 0)
              ? distanceMeters / 1000.0
              : null;

      int? durationMinutes;
      if (durationSeconds != null && durationSeconds >= 0) {
        durationMinutes =
            durationSeconds > 0
                ? (durationSeconds / 60.0).round().clamp(1, 9999)
                : 0;
      }

      return {
        'points': points,
        'distance_km': distanceKm,
        'duration_minutes': durationMinutes,
      };
    } catch (_) {
      return null;
    }
  }

  /// GET /orders/{id}/temuan
  static Future<List<TemuanTambahanModel>> getOrderTemuan(int orderId) async {
    if (orderId <= 0) return const [];

    final uri = Uri.parse('$baseUrl/orders/$orderId/temuan');
    final token = await getToken();

    try {
      final response = await client
          .get(uri, headers: _defaultHeaders(token: token))
          .timeout(_timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final body = _tryDecodeMap(response.body);
        throw Exception(
          _extractErrorMessage(
            body,
            'Gagal memuat temuan tambahan (HTTP ${response.statusCode}).',
          ),
        );
      }

      final decoded = jsonDecode(response.body);
      List<dynamic> rawList;
      if (decoded is List) {
        rawList = decoded;
      } else if (decoded is Map<String, dynamic>) {
        if (decoded['success'] == false) {
          throw Exception(
            _extractErrorMessage(decoded, 'Gagal memuat temuan tambahan.'),
          );
        }
        final dynamic data = decoded['data'];
        rawList = data is List ? data : const [];
      } else {
        rawList = const [];
      }

      return rawList
          .whereType<Map<String, dynamic>>()
          .map(TemuanTambahanModel.fromJson)
          .toList();
    } on TimeoutException {
      throw Exception('Waktu koneksi habis saat memuat temuan tambahan.');
    } catch (e) {
      if (e is Exception) {
        final text = e.toString().replaceFirst('Exception: ', '');
        if (text.contains('Gagal memuat') || text.contains('Waktu koneksi')) {
          rethrow;
        }
      }
      throw Exception('Tidak dapat terhubung ke server untuk memuat temuan.');
    }
  }

  /// PATCH /temuan/{temuanId}/respon
  static Future<Map<String, dynamic>> respondTemuan({
    required int temuanId,
    required String statusApproval,
  }) async {
    final uri = Uri.parse('$baseUrl/temuan/$temuanId/respon');
    final token = await getToken();

    try {
      final response = await client
          .patch(
            uri,
            headers: _defaultHeaders(token: token),
            body: jsonEncode({
              'status_approval': statusApproval.trim(),
            }),
          )
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body == null || body['success'] != false);

      if (isSuccess) {
        final dynamic rawData = body?['data'];
        final Map<String, dynamic>? dataMap =
            rawData is Map<String, dynamic> ? rawData : null;
        final dynamic rawSummary = body?['order_summary'];
        final Map<String, dynamic>? summaryMap =
            rawSummary is Map<String, dynamic> ? rawSummary : null;

        final TemuanTambahanModel? updatedTemuan =
            dataMap != null ? TemuanTambahanModel.fromJson(dataMap) : null;

        final double? biayaUtama = _tryParseDouble(
          summaryMap?['biaya_utama'] ?? dataMap?['biaya_utama'],
        );
        final double? biayaTambahanTotal = _tryParseDouble(
          summaryMap?['biaya_tambahan_total'] ??
              dataMap?['biaya_tambahan_total'],
        );
        final double? biayaFinal = _tryParseDouble(
          summaryMap?['biaya_final'] ?? dataMap?['biaya_final'],
        );

        return {
          'success': true,
          'message': (body?['message'] ??
                  'Respon temuan tambahan berhasil disimpan')
              .toString(),
          'data': updatedTemuan,
          'biaya_utama': biayaUtama,
          'biaya_tambahan_total': biayaTambahanTotal,
          'biaya_final': biayaFinal,
        };
      }

      return {
        'success': false,
        'message': _extractErrorMessage(
          body,
          'Gagal menyimpan respon temuan (HTTP ${response.statusCode}).',
        ),
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Koneksi ke server timeout saat merespon temuan.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server untuk merespon temuan.',
      };
    }
  }

  /// POST /orders/{id}/bayar
  static Future<Map<String, dynamic>> payOrder({
    required int orderId,
    String metode = 'qris',
  }) async {
    final uri = Uri.parse('$baseUrl/orders/$orderId/bayar');
    final token = await getToken();

    try {
      final response = await client
          .post(
            uri,
            headers: _defaultHeaders(token: token),
            body: jsonEncode({
              'metode': metode.trim(),
            }),
          )
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body == null || body['success'] != false);

      if (isSuccess) {
        final dynamic rawData = body?['data'];
        final Map<String, dynamic> dataMap =
            rawData is Map<String, dynamic> ? rawData : {};

        return {
          'success': true,
          'message':
              (body?['message'] ?? 'Pembayaran berhasil dikonfirmasi').toString(),
          'status': (dataMap['status'] ?? 'settlement').toString(),
          'transaction_id': dataMap['transaction_id']?.toString(),
          'metode': (dataMap['metode'] ?? metode).toString(),
          'jumlah': _tryParseDouble(dataMap['jumlah']),
          'data': dataMap,
        };
      }

      return {
        'success': false,
        'statusCode': response.statusCode,
        if (body?['errors'] != null) 'errors': body!['errors'],
        'message': _extractErrorMessage(
          body,
          response.statusCode == 422
              ? 'Pembayaran tidak dapat diproses (HTTP 422). Pastikan status pesanan sudah selesai dan belum dibayar.'
              : 'Gagal memproses pembayaran (HTTP ${response.statusCode}).',
        ),
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Koneksi ke server timeout saat memproses pembayaran.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server untuk pembayaran.',
      };
    }
  }

  /// POST /orders/{id}/rating
  static Future<Map<String, dynamic>> submitOrderRating({
    required int orderId,
    required int pelangganId,
    required int teknisiId,
    required int skor,
    String? ulasan,
  }) async {
    final uri = Uri.parse('$baseUrl/orders/$orderId/rating');
    final token = await getToken();
    final trimmedUlasan = ulasan?.trim();

    try {
      final response = await client
          .post(
            uri,
            headers: _defaultHeaders(token: token),
            body: jsonEncode({
              'pelanggan_id': pelangganId,
              'teknisi_id': teknisiId,
              'skor': skor,
              'ulasan': (trimmedUlasan != null && trimmedUlasan.isNotEmpty)
                  ? trimmedUlasan
                  : null,
            }),
          )
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      final isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body == null || body['success'] != false);

      if (isSuccess) {
        final dynamic rawData = body?['data'];
        final Map<String, dynamic> dataMap =
            rawData is Map<String, dynamic> ? rawData : {};
        return {
          'success': true,
          'message': (body?['message'] ?? 'Rating dan ulasan berhasil disimpan')
              .toString(),
          'data': dataMap,
        };
      }

      return {
        'success': false,
        'statusCode': response.statusCode,
        'message': _extractErrorMessage(
          body,
          'Gagal mengirim rating (HTTP ${response.statusCode}).',
        ),
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Koneksi ke server timeout saat mengirim rating.',
      };
    } catch (_) {
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server untuk mengirim rating.',
      };
    }
  }

  /// GET /notifications?role=pelanggan&user_id={id}
  static Future<List<NotificationModel>> getNotifications({
    String? role,
    String? userId,
  }) async {
    final effectiveRole = role ?? await getUserRole();
    final effectiveUserId = userId ?? await getUserId();

    if (effectiveUserId == null || effectiveUserId.isEmpty) {
      return [];
    }

    final token = await getToken();
    final uri = Uri.parse('$baseUrl/notifications').replace(
      queryParameters: {
        'role': effectiveRole,
        'user_id': effectiveUserId,
      },
    );

    try {
      final response = await client
          .get(uri, headers: _defaultHeaders(token: token))
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          body != null &&
          body['success'] == true) {
        final rawList = body['data'];
        if (rawList is List) {
          return rawList
              .map((item) => NotificationModel.fromJson(
                  Map<String, dynamic>.from(item as Map)))
              .toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  /// Key SharedPreferences untuk melacak notifikasi yang sudah dibaca:
  /// read_notification_ids_<role>_<userId>
  static String readNotificationsKey(String role, String userId) =>
      'read_notification_ids_${role}_$userId';

  /// Mengambil daftar ID notifikasi yang sudah dibaca oleh user saat ini
  static Future<Set<int>> getReadNotificationIds({
    String? role,
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final effectiveRole = role ?? await getUserRole();
    final effectiveUserId = userId ?? await getUserId() ?? 'guest';
    final key = readNotificationsKey(effectiveRole, effectiveUserId);
    final rawList = prefs.getStringList(key) ?? [];
    return rawList.map((e) => int.tryParse(e)).whereType<int>().toSet();
  }

  /// Menandai daftar ID notifikasi sebagai sudah dibaca
  static Future<void> markNotificationsAsRead(
    List<int> ids, {
    String? role,
    String? userId,
  }) async {
    if (ids.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final effectiveRole = role ?? await getUserRole();
    final effectiveUserId = userId ?? await getUserId() ?? 'guest';
    final key = readNotificationsKey(effectiveRole, effectiveUserId);
    final existing = (prefs.getStringList(key) ?? []).toSet();
    for (final id in ids) {
      existing.add(id.toString());
    }
    await prefs.setStringList(key, existing.toList());
    unreadNotificationCount.value = 0;
  }

  /// Menghitung jumlah notifikasi yang belum dibaca
  static Future<int> getUnreadNotificationCount(
    List<NotificationModel> notifications, {
    String? role,
    String? userId,
  }) async {
    final readIds = await getReadNotificationIds(role: role, userId: userId);
    final count = notifications.where((n) => !readIds.contains(n.id)).length;
    unreadNotificationCount.value = count;
    return count;
  }

  // --- SharedPreferences Session & Location Helpers ---

  static Future<void> saveSession({
    required String token,
    required String id,
    required String nama,
    required String noTelepon,
    String? fotoProfil,
    String? role,
  }) async {
    AuthSessionManager.resetGuard();
    await SessionStorage.saveSession(
      token: token,
      id: id,
      nama: nama,
      noTelepon: noTelepon,
      fotoProfil: fotoProfil,
      role: role,
    );
  }

  static Future<String> getUserRole() => SessionStorage.getUserRole();

  /// Mengecek apakah sesi login (`token` serta `user_id` / `id`) tersedia dan tidak kosong.
  static Future<bool> hasActiveSession() => SessionStorage.hasActiveSession();

  static Future<void> saveLocationData({
    String? alamat,
    double? lat,
    double? lng,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (lat != null) {
      await prefs.setDouble(_keySavedLat, lat);
    }
    if (lng != null) {
      await prefs.setDouble(_keySavedLng, lng);
    }
    if (alamat != null) {
      await prefs.setString(_keySavedAlamat, alamat.trim());
    }
  }

  static Future<Map<String, dynamic>> getSavedLocationData() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'saved_lat': prefs.getDouble(_keySavedLat),
      'saved_lng': prefs.getDouble(_keySavedLng),
      'saved_alamat': prefs.getString(_keySavedAlamat),
    };
  }

  static Future<String?> getToken() => SessionStorage.getToken();

  static Future<String?> getUserId() => SessionStorage.getUserId();

  static Future<String?> getUserName() => SessionStorage.getUserName();

  static Future<String?> getUserPhone() => SessionStorage.getUserPhone();

  static Future<Map<String, String?>> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final profile = await SessionStorage.readUserProfileFields();
    final userIdStr = profile['id'];
    final rawFoto = profile['raw_foto_profil'];
    return {
      'token': profile['token'],
      'id': userIdStr,
      'nama': profile['nama'],
      'no_telepon': profile['no_telepon'],
      'foto_profil': resolveProfilePhotoUrl(rawFoto, userId: userIdStr),
      'saved_alamat': prefs.getString(_keySavedAlamat),
    };
  }

  /// Menyusun URL gambar QRIS dengan query parameter versi dari `updated_at`
  /// agar cache gambar otomatis terbarui saat Admin mengganti QRIS di web.
  /// Tidak menambahkan query `v` pada presigned URL agar signature tidak rusak.
  static String? buildVersionedQrisUrl(dynamic rawQrisUrl, dynamic updatedAt) {
    if (rawQrisUrl == null) return null;
    final trimmed = rawQrisUrl.toString().trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return null;

    final resolved = ApiConfig.resolveUrl(trimmed);
    final parsed = Uri.tryParse(resolved);
    if (parsed == null) return resolved;

    final hasSignedQuery = parsed.queryParameters.keys.any((k) {
      final lower = k.toLowerCase();
      return lower == 'x-amz-signature' ||
          lower == 'signature' ||
          lower == 'awsaccesskeyid' ||
          lower == 'x-amz-credential';
    });
    if (hasSignedQuery) {
      return resolved;
    }

    final version = (updatedAt ?? '').toString().trim();
    if (version.isEmpty || version.toLowerCase() == 'null') {
      return resolved;
    }

    final params = Map<String, String>.from(parsed.queryParameters);
    params['v'] = version;
    return parsed.replace(queryParameters: params).toString();
  }

  static bool _isRawUnsignedS3Url(String url) {
    final parsed = Uri.tryParse(url);
    if (parsed == null) return false;
    final host = parsed.host.toLowerCase();
    final isS3Host = host.contains('.s3.') ||
        host.endsWith('s3.amazonaws.com') ||
        host.endsWith('.r2.cloudflarestorage.com');
    if (!isS3Host) return false;
    final hasSignature = parsed.queryParameters.keys.any((k) {
      final lower = k.toLowerCase();
      return lower == 'x-amz-signature' ||
          lower == 'signature' ||
          lower == 'awsaccesskeyid';
    });
    return !hasSignature;
  }

  /// Mengambil konfigurasi QRIS dinamis dari `GET /api/settings/qris`.
  static Future<QrisSetting> getQrisSetting() async {
    try {
      final token = await getToken();
      final uri = Uri.parse('$baseUrl/settings/qris');
      final response = await client
          .get(uri, headers: _defaultHeaders(token: token))
          .timeout(_timeout);

      final body = _tryDecodeMap(response.body);
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          body != null) {
        final dataMap = body['data'] is Map
            ? Map<String, dynamic>.from(body['data'] as Map)
            : body;
        final rawUpdatedAt = dataMap['updated_at']?.toString().trim();
        final updatedAt = (rawUpdatedAt != null &&
                rawUpdatedAt.isNotEmpty &&
                rawUpdatedAt.toLowerCase() != 'null')
            ? rawUpdatedAt
            : null;
        final rawCandidate = dataMap['qris_image_url'] ??
            dataMap['proxy_url'] ??
            dataMap['image_url'] ??
            dataMap['qris_url'];
        var versionedUrl = buildVersionedQrisUrl(rawCandidate, updatedAt);
        if (versionedUrl != null && _isRawUnsignedS3Url(versionedUrl)) {
          versionedUrl = '$baseUrl/settings/qris/image';
        }
        return QrisSetting(
          qrisUrl: versionedUrl,
          updatedAt: updatedAt,
          success: true,
        );
      }

      return QrisSetting(
        success: false,
        message: _extractErrorMessage(
          body,
          'QRIS belum tersedia, silakan hubungi admin',
        ),
      );
    } catch (_) {
      return const QrisSetting(
        success: false,
        message: 'QRIS belum tersedia, silakan hubungi admin',
      );
    }
  }

  /// POST /auth/logout
  /// Mengirim request logout ke server dengan bearer token, dan di blok `finally`
  /// selalu menghapus sesi lokal meski request gagal, timeout, atau token tidak valid.
  static Future<void> logout() async {
    try {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        final uri = Uri.parse('$baseUrl/auth/logout');
        await client
            .post(uri, headers: _defaultHeaders(token: token))
            .timeout(_timeout);
      }
    } catch (_) {
      // Tetap lanjutkan pembersihan sesi lokal meski request server gagal/timeout.
    } finally {
      await clearSession();
    }
  }

  static Future<void> clearSession() async {
    await SessionStorage.clearSession();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keySavedLat);
    await prefs.remove(_keySavedLng);
    await prefs.remove(_keySavedAlamat);
  }
}
