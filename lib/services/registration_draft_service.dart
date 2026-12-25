import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class RegistrationDraft {
  final String nama;
  final String noTelepon;
  final String? email;
  /// PIN hanya disimpan di memori selama alur registrasi/OTP aktif
  /// dan tidak pernah diserialisasi ke penyimpanan lokal.
  final String pin;
  final String alamatDetail;
  final double lokasiLat;
  final double lokasiLng;
  final int? otpExpiresAtEpochMs;
  final int? otpLockedUntilEpochMs;
  final String? otpInput;
  final bool otpVerified;
  final String? otpVerificationToken;

  const RegistrationDraft({
    required this.nama,
    required this.noTelepon,
    this.email,
    this.pin = '',
    required this.alamatDetail,
    required this.lokasiLat,
    required this.lokasiLng,
    this.otpExpiresAtEpochMs,
    this.otpLockedUntilEpochMs,
    this.otpInput,
    this.otpVerified = false,
    this.otpVerificationToken,
  });

  String get contactDisplay =>
      (email != null && email!.trim().isNotEmpty)
          ? email!.trim().toLowerCase()
          : noTelepon;

  RegistrationDraft copyWith({
    String? nama,
    String? noTelepon,
    String? email,
    String? pin,
    String? alamatDetail,
    double? lokasiLat,
    double? lokasiLng,
    int? otpExpiresAtEpochMs,
    bool clearOtpExpiry = false,
    int? otpLockedUntilEpochMs,
    bool clearOtpLock = false,
    String? otpInput,
    bool? otpVerified,
    String? otpVerificationToken,
    bool clearOtpVerification = false,
  }) {
    return RegistrationDraft(
      nama: nama ?? this.nama,
      noTelepon: noTelepon ?? this.noTelepon,
      email: (email ?? this.email)?.trim().toLowerCase(),
      pin: pin ?? this.pin,
      alamatDetail: alamatDetail ?? this.alamatDetail,
      lokasiLat: lokasiLat ?? this.lokasiLat,
      lokasiLng: lokasiLng ?? this.lokasiLng,
      otpExpiresAtEpochMs:
          clearOtpExpiry ? null : (otpExpiresAtEpochMs ?? this.otpExpiresAtEpochMs),
      otpLockedUntilEpochMs:
          clearOtpLock ? null : (otpLockedUntilEpochMs ?? this.otpLockedUntilEpochMs),
      otpInput: otpInput ?? this.otpInput,
      otpVerified: clearOtpVerification ? false : (otpVerified ?? this.otpVerified),
      otpVerificationToken: clearOtpVerification
          ? null
          : (otpVerificationToken ?? this.otpVerificationToken),
    );
  }

  int remainingCooldownSeconds({DateTime? now}) {
    final expiry = otpExpiresAtEpochMs;
    if (expiry == null) return 0;
    final currentMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final diffMs = expiry - currentMs;
    if (diffMs <= 0) return 0;
    return (diffMs / 1000).ceil();
  }

  int remainingLockSeconds({DateTime? now}) {
    final lockedUntil = otpLockedUntilEpochMs;
    if (lockedUntil == null) return 0;
    final currentMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final diffMs = lockedUntil - currentMs;
    if (diffMs <= 0) return 0;
    return (diffMs / 1000).ceil();
  }

  Map<String, dynamic> toJson() {
    final normalizedEmail = email?.trim().toLowerCase();
    return {
      'nama': nama.trim(),
      'no_telepon': noTelepon.trim(),
      if (normalizedEmail != null && normalizedEmail.isNotEmpty)
        'email': normalizedEmail,
      'alamat_detail': alamatDetail.trim(),
      'lokasi_lat': lokasiLat,
      'lokasi_lng': lokasiLng,
      if (otpExpiresAtEpochMs != null)
        'otp_expires_at_epoch_ms': otpExpiresAtEpochMs,
      if (otpLockedUntilEpochMs != null)
        'otp_locked_until_epoch_ms': otpLockedUntilEpochMs,
      if (otpInput != null && otpInput!.isNotEmpty) 'otp_input': otpInput,
      if (otpVerified) 'otp_verified': true,
      if (otpVerificationToken != null && otpVerificationToken!.isNotEmpty)
        'otp_verification_token': otpVerificationToken,
    };
  }

  factory RegistrationDraft.fromJson(Map<String, dynamic> json) {
    return RegistrationDraft(
      nama: (json['nama'] ?? '').toString().trim(),
      noTelepon: (json['no_telepon'] ?? '').toString().trim(),
      email: json['email']?.toString().trim().toLowerCase(),
      pin: '',
      alamatDetail: (json['alamat_detail'] ?? '').toString().trim(),
      lokasiLat: (json['lokasi_lat'] as num?)?.toDouble() ?? 0.0,
      lokasiLng: (json['lokasi_lng'] as num?)?.toDouble() ?? 0.0,
      otpExpiresAtEpochMs: (json['otp_expires_at_epoch_ms'] as num?)?.toInt(),
      otpLockedUntilEpochMs:
          (json['otp_locked_until_epoch_ms'] as num?)?.toInt(),
      otpInput: json['otp_input']?.toString(),
      otpVerified: json['otp_verified'] == true,
      otpVerificationToken: json['otp_verification_token']?.toString(),
    );
  }
}

class RegistrationDraftService {
  static const String _keyDraft = 'registration_draft_v1';

  static Future<void> saveDraft(RegistrationDraft draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDraft, jsonEncode(draft.toJson()));
  }

  static Future<RegistrationDraft?> loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyDraft);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return RegistrationDraft.fromJson(decoded);
      }
      if (decoded is Map) {
        return RegistrationDraft.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  static int computeExpiryEpochMsFromTtl(int ttlSeconds, {DateTime? now}) {
    final safeSeconds = ttlSeconds < 0 ? 0 : ttlSeconds;
    final baseMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    return baseMs + (safeSeconds * 1000);
  }

  static Future<RegistrationDraft?> updateOtpExpiryFromTtl(
    int ttlSeconds, {
    DateTime? now,
  }) async {
    final current = await loadDraft();
    if (current == null) return null;
    final updated = current.copyWith(
      otpExpiresAtEpochMs: computeExpiryEpochMsFromTtl(ttlSeconds, now: now),
    );
    await saveDraft(updated);
    return updated;
  }

  static Future<void> saveOtpInput(String otpInput) async {
    final current = await loadDraft();
    if (current == null) return;
    await saveDraft(current.copyWith(otpInput: otpInput));
  }

  static Future<void> clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyDraft);
  }
}
