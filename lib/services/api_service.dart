import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/customer_order_model.dart';
import '../models/layanan_model.dart';
import '../models/notification_model.dart';
import '../models/temuan_tambahan_model.dart';
import '../models/unit_ac_model.dart';

class ApiService {
  static http.Client client = http.Client();

  static const Duration _timeout = Duration(seconds: 15);

  static const String _keyToken = 'token';
  static const String _keyUserId = 'user_id';
  static const String _keyUserNama = 'user_nama';
  static const String _keyUserNoTelepon = 'user_no_telepon';
  static const String _keyUserFotoProfil = 'user_foto_profil';
  static const String _keySavedLat = 'saved_lat';
  static const String _keySavedLng = 'saved_lng';
  static const String _keySavedAlamat = 'saved_alamat';

  /// Base URL dinamis:
  /// - Web/Chrome: http://127.0.0.1:8000/api
  /// - Android Emulator: http://10.0.2.2:8000/api
  /// - Platform lain (Desktop/iOS Simulator): http://127.0.0.1:8000/api
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://127.0.0.1:8000/api';
  }

  static Map<String, String> _defaultHeaders({String? token}) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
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
    required String pin,
    String? alamatDetail,
    double? lokasiLat,
    double? lokasiLng,
  }) async {
    final uri = Uri.parse('$baseUrl/auth/register/pelanggan');
    final normalizedPhone = normalizePhone(noTelepon);

    final payload = <String, dynamic>{
      'nama': nama.trim(),
      'no_telepon': normalizedPhone,
      'pin': pin.trim(),
      if (alamatDetail != null && alamatDetail.trim().isNotEmpty)
        'alamat_detail': alamatDetail.trim(),
      'lokasi_lat': ?lokasiLat,
      'lokasi_lng': ?lokasiLng,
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

      return {
        'success': false,
        'message': _extractErrorMessage(
          body,
          'Registrasi gagal (HTTP ${response.statusCode}).',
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
        final String? userFoto = userMap['foto_profil']?.toString();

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

        final String nama =
            (userMap['nama'] ?? dataMap['nama'] ?? '').toString().trim();
        final String noTelepon =
            (userMap['no_telepon'] ?? dataMap['no_telepon'] ?? '')
                .toString()
                .trim();
        final String? fotoProfil =
            (userMap['foto_profil'] ?? dataMap['foto_profil'])?.toString();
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
        if (fotoProfil != null) {
          await prefs.setString(_keyUserFotoProfil, fotoProfil);
        }
        await saveLocationData(
          alamat: alamatDetail.isNotEmpty ? alamatDetail : null,
          lat: lokasiLat,
          lng: lokasiLng,
        );

        return {
          'success': true,
          'data': {
            'id': (userMap['id'] ?? cleanId).toString(),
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

    final payload = <String, dynamic>{
      if (nama != null && nama.trim().isNotEmpty) 'nama': nama.trim(),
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
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '').trim());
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
        'message': _extractErrorMessage(
          body,
          'Gagal memproses pembayaran (HTTP ${response.statusCode}).',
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
  }

  /// Menghitung jumlah notifikasi yang belum dibaca
  static Future<int> getUnreadNotificationCount(
    List<NotificationModel> notifications, {
    String? role,
    String? userId,
  }) async {
    final readIds = await getReadNotificationIds(role: role, userId: userId);
    return notifications.where((n) => !readIds.contains(n.id)).length;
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
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyToken, token);
    await prefs.setString(_keyUserId, id);
    await prefs.setString('id', id);
    await prefs.setString(_keyUserNama, nama);
    await prefs.setString(_keyUserNoTelepon, noTelepon);
    await prefs.setString('role', role ?? 'pelanggan');
    if (fotoProfil != null) {
      await prefs.setString(_keyUserFotoProfil, fotoProfil);
    }
  }

  static Future<String> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('role') ?? prefs.getString('user_role');
    return (role != null && role.trim().isNotEmpty) ? role.trim() : 'pelanggan';
  }

  /// Mengecek apakah sesi login (`token` serta `user_id` / `id`) tersedia dan tidak kosong.
  static Future<bool> hasActiveSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = (prefs.getString(_keyToken) ?? '').trim();
    final rawUserId = prefs.get(_keyUserId) ?? prefs.get('id');
    final userId = (rawUserId?.toString() ?? '').trim();
    return token.isNotEmpty && userId.isNotEmpty;
  }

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

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyToken);
  }

  static Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.get(_keyUserId) ?? prefs.get('id');
    final value = raw?.toString().trim();
    return (value != null && value.isNotEmpty) ? value : null;
  }

  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserNama) ?? prefs.getString('nama');
  }

  static Future<String?> getUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserNoTelepon) ?? prefs.getString('no_telepon');
  }

  static Future<Map<String, String?>> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final rawId = prefs.get(_keyUserId) ?? prefs.get('id');
    return {
      'token': prefs.getString(_keyToken),
      'id': rawId?.toString(),
      'nama': prefs.getString(_keyUserNama) ?? prefs.getString('nama'),
      'no_telepon':
          prefs.getString(_keyUserNoTelepon) ?? prefs.getString('no_telepon'),
      'foto_profil': prefs.getString(_keyUserFotoProfil) ?? prefs.getString('foto_profil'),
      'saved_alamat': prefs.getString(_keySavedAlamat),
    };
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUserId);
    await prefs.remove('id');
    await prefs.remove(_keyUserNama);
    await prefs.remove('nama');
    await prefs.remove(_keyUserNoTelepon);
    await prefs.remove('no_telepon');
    await prefs.remove(_keyUserFotoProfil);
    await prefs.remove('foto_profil');
    await prefs.remove('role');
    await prefs.remove('user_role');
    await prefs.remove(_keySavedLat);
    await prefs.remove(_keySavedLng);
    await prefs.remove(_keySavedAlamat);
  }
}
