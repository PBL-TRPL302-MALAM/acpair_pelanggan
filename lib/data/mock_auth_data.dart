library;

/// Mock Data Mentah (Simulasi Data JS / JSON Tanpa Database)
/// Untuk Proyek ACPair (Digitalisasi Service AC Berbasis Mobile dan Geolokasi)

class MockUserData {
  final String id;
  final String name;
  final String phone;
  final String role; // 'customer', 'teknisi', 'admin'
  final String avatar;
  final Map<String, dynamic> extraInfo;

  const MockUserData({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    this.avatar = '',
    this.extraInfo = const {},
  });
}

class MockAuthRepository {
  // Mock Data Mentah Pengguna
  static final List<MockUserData> _users = [
    const MockUserData(
      id: "CUST-001",
      name: "Budi Santoso",
      phone: "81288239014",
      role: "customer",
      extraInfo: {
        "address": "Jl. Sudirman No. 45, Jakarta Selatan",
        "saved_units": ["Daikin Inverter 1 PK", "Panasonic Eco 0.5 PK"],
        "active_order": null,
      },
    ),
    const MockUserData(
      id: "TEK-101",
      name: "Hendra Pratama",
      phone: "81234567890",
      role: "teknisi",
      extraInfo: {
        "rating": 4.9,
        "completed_jobs": 148,
        "status": "Online & Tersedia",
        "specialties": ["Cuci AC Rutin", "Perbaikan Freon R32", "Bongkar Pasang"],
        "current_lat": -6.2088,
        "current_lng": 106.8456,
      },
    ),
    const MockUserData(
      id: "ADM-999",
      name: "Admin Operasional ACPair",
      phone: "81199887766",
      role: "admin",
      extraInfo: {
        "branch": "Headquarters Jakarta",
        "access_level": "Super Administrator",
      },
    ),
  ];

  // Default Mock OTP untuk kemudahan testing
  static const String defaultOtp = "1234";

  /// Cari pengguna berdasarkan nomor WhatsApp (format tanpa +62 / 0 depan)
  static MockUserData? findUserByPhone(String rawPhone) {
    final cleanPhone = normalizePhoneNumber(rawPhone);
    try {
      return _users.firstWhere((u) => u.phone == cleanPhone);
    } catch (_) {
      return null;
    }
  }

  /// Normalisasi nomor telepon
  static String normalizePhoneNumber(String phone) {
    var cleaned = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.startsWith('62')) {
      cleaned = cleaned.substring(2);
    } else if (cleaned.startsWith('0')) {
      cleaned = cleaned.substring(1);
    }
    return cleaned;
  }

  /// Simulasi verifikasi OTP
  static Future<Map<String, dynamic>> verifyOtp({
    required String rawPhone,
    required String otp,
  }) async {
    // Simulasi delay jaringan cepat
    await Future.delayed(const Duration(milliseconds: 600));

    if (otp != defaultOtp) {
      return {
        "success": false,
        "message": "Kode OTP salah! Gunakan kode demo: $defaultOtp",
      };
    }

    final cleanPhone = normalizePhoneNumber(rawPhone);
    var user = findUserByPhone(cleanPhone);

    // Jika belum terdaftar, buat akun customer baru otomatis
    user ??= MockUserData(
      id: "CUST-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}",
      name: "Pelanggan Baru",
      phone: cleanPhone,
      role: "customer",
    );

    return {
      "success": true,
      "message": "Berhasil masuk ke ACPair!",
      "user": user,
    };
  }

  /// Tambah user baru (registrasi)
  static void registerUser(MockUserData newUser) {
    _users.add(newUser);
  }

  static List<MockUserData> getAllUsers() => List.unmodifiable(_users);
}
