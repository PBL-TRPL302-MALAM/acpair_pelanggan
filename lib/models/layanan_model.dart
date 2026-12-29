import 'package:flutter/material.dart';

class LayananKategoriStyle {
  final IconData icon;
  final Color backgroundColor;
  final Color accentColor;

  const LayananKategoriStyle({
    required this.icon,
    required this.backgroundColor,
    required this.accentColor,
  });
}

/// Pemetaan ikon dan warna kategori layanan berdasarkan field `kategori`
/// dari `GET /api/layanan`.
LayananKategoriStyle kategoriStyle(String? kategori) {
  final normalized = (kategori ?? '').trim().toLowerCase();
  switch (normalized) {
    case 'pembersihan':
      return const LayananKategoriStyle(
        icon: Icons.cleaning_services_rounded,
        backgroundColor: Color(0xFFE0F2FE),
        accentColor: Color(0xFF0891B2),
      );
    case 'freon':
      return const LayananKategoriStyle(
        icon: Icons.ac_unit_rounded,
        backgroundColor: Color(0xFFCCFBF1),
        accentColor: Color(0xFF0D9488),
      );
    case 'perbaikan':
      return const LayananKategoriStyle(
        icon: Icons.build_rounded,
        backgroundColor: Color(0xFFFEF3C7),
        accentColor: Color(0xFFD97706),
      );
    case 'instalasi':
      return const LayananKategoriStyle(
        icon: Icons.settings_suggest_rounded,
        backgroundColor: Color(0xFFEDE9FE),
        accentColor: Color(0xFF4F46E5),
      );
    default:
      return const LayananKategoriStyle(
        icon: Icons.home_repair_service_rounded,
        backgroundColor: Color(0xFFEFF6FF),
        accentColor: Color(0xFF006699),
      );
  }
}

class LayananModel {
  final int id;
  final String nama;
  final String deskripsi;
  final double harga;
  final String? kategori;
  final String? estimasiDurasi;

  const LayananModel({
    required this.id,
    required this.nama,
    required this.deskripsi,
    required this.harga,
    this.kategori,
    this.estimasiDurasi,
  });

  factory LayananModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final parsedId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ?? 0;

    final rawHarga =
        json['harga'] ?? json['harga_dasar'] ?? json['tarif'] ?? json['price'] ?? 0;
    final parsedHarga = rawHarga is num
        ? rawHarga.toDouble()
        : double.tryParse(rawHarga.toString().replaceAll(',', '')) ?? 0.0;

    final rawNama = json['nama_layanan'] ??
        json['nama_paket'] ??
        json['nama'] ??
        json['title'] ??
        'Layanan AC';

    final rawDeskripsi =
        json['deskripsi'] ?? json['keterangan'] ?? json['description'] ?? '';

    final rawKategori = json['kategori'] ?? json['category'];
    final parsedKategori = rawKategori?.toString().trim();

    return LayananModel(
      id: parsedId,
      nama: rawNama.toString().trim(),
      deskripsi: rawDeskripsi.toString().trim(),
      harga: parsedHarga,
      kategori: (parsedKategori != null && parsedKategori.isNotEmpty)
          ? parsedKategori
          : null,
      estimasiDurasi:
          (json['estimasi_durasi'] ?? json['durasi'])?.toString(),
    );
  }

  String get formattedHarga {
    final intVal = harga.round();
    final digits = intVal.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final posFromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buffer.write('.');
      }
    }
    return 'Rp ${buffer.toString()}';
  }

  LayananKategoriStyle get style => kategoriStyle(kategori);

  IconData get icon => style.icon;

  Color get backgroundColor => style.backgroundColor;

  Color get iconColor => style.accentColor;
}
