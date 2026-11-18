import 'package:flutter/material.dart';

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

    return LayananModel(
      id: parsedId,
      nama: rawNama.toString().trim(),
      deskripsi: rawDeskripsi.toString().trim(),
      harga: parsedHarga,
      kategori: (json['kategori'] ?? json['category'])?.toString(),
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

  IconData get icon {
    final text = '${nama.toLowerCase()} ${(kategori ?? '').toLowerCase()}';
    if (text.contains('cuci') || text.contains('clean')) {
      return Icons.wind_power_rounded;
    }
    if (text.contains('freon') || text.contains('isi')) {
      return Icons.gas_meter_outlined;
    }
    if (text.contains('bongkar') || text.contains('pasang') || text.contains('instal')) {
      return Icons.speed_rounded;
    }
    if (text.contains('perbaikan') || text.contains('repair') || text.contains('bocor')) {
      return Icons.build_circle_outlined;
    }
    if (text.contains('overhaul') || text.contains('turun')) {
      return Icons.engineering_outlined;
    }
    return Icons.ac_unit_rounded;
  }

  Color get backgroundColor {
    final text = '${nama.toLowerCase()} ${(kategori ?? '').toLowerCase()}';
    if (text.contains('cuci') || text.contains('clean')) {
      return const Color(0xFFE0F2FE);
    }
    if (text.contains('freon') || text.contains('isi')) {
      return const Color(0xFFDCFCE7);
    }
    if (text.contains('bongkar') || text.contains('pasang') || text.contains('instal')) {
      return const Color(0xFFEDE9FE);
    }
    if (text.contains('perbaikan') || text.contains('repair') || text.contains('bocor')) {
      return const Color(0xFFFEF3C7);
    }
    const palette = [
      Color(0xFFE0F2FE),
      Color(0xFFDCFCE7),
      Color(0xFFEDE9FE),
      Color(0xFFFEF3C7),
    ];
    return palette[id.abs() % palette.length];
  }

  Color get iconColor {
    final text = '${nama.toLowerCase()} ${(kategori ?? '').toLowerCase()}';
    if (text.contains('cuci') || text.contains('clean')) {
      return const Color(0xFF0284C7);
    }
    if (text.contains('freon') || text.contains('isi')) {
      return const Color(0xFF16A34A);
    }
    if (text.contains('bongkar') || text.contains('pasang') || text.contains('instal')) {
      return const Color(0xFF7C3AED);
    }
    if (text.contains('perbaikan') || text.contains('repair') || text.contains('bocor')) {
      return const Color(0xFFD97706);
    }
    const palette = [
      Color(0xFF0284C7),
      Color(0xFF16A34A),
      Color(0xFF7C3AED),
      Color(0xFFD97706),
    ];
    return palette[id.abs() % palette.length];
  }
}
