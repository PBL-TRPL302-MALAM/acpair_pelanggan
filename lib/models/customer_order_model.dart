import 'package:flutter/material.dart';

class CustomerOrderModel {
  final int id;
  final int pelangganId;
  final int? teknisiId;
  final int? unitAcId;
  final int layananId;
  final String namaLayanan;
  final String? namaTeknisi;
  final double lokasiLat;
  final double lokasiLng;
  final String alamatDetail;
  final String jadwal;
  final String status;
  final String? metodePembayaran;
  final double biayaUtama;
  final double biayaTambahanTotal;
  final double biayaFinal;
  final String? createdAt;
  final String? statusPembayaran;
  final String? transactionId;
  final bool isRated;
  final int? ratingSkor;
  final String? ratingUlasan;

  const CustomerOrderModel({
    required this.id,
    required this.pelangganId,
    this.teknisiId,
    this.unitAcId,
    required this.layananId,
    required this.namaLayanan,
    this.namaTeknisi,
    required this.lokasiLat,
    required this.lokasiLng,
    required this.alamatDetail,
    required this.jadwal,
    required this.status,
    this.metodePembayaran,
    required this.biayaUtama,
    required this.biayaTambahanTotal,
    required this.biayaFinal,
    this.createdAt,
    this.statusPembayaran,
    this.transactionId,
    this.isRated = false,
    this.ratingSkor,
    this.ratingUlasan,
  });

  factory CustomerOrderModel.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic v, {int fallback = 0}) {
      if (v == null) return fallback;
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v.toString().trim()) ?? fallback;
    }

    int? parseNullableInt(dynamic v) {
      if (v == null) return null;
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v.toString().trim());
    }

    double parseDouble(dynamic v, {double fallback = 0.0}) {
      if (v == null) return fallback;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString().replaceAll(',', '').trim()) ??
          fallback;
    }

    final rawNamaTeknisi = json['nama_teknisi']?.toString().trim();
    final rawMetode = json['metode_pembayaran']?.toString().trim();
    final rawStatusBayar =
        (json['status_pembayaran'] ?? json['payment_status'])?.toString().trim();
    final rawTrxId = json['transaction_id']?.toString().trim();
    final rawSkor = parseNullableInt(json['rating_skor'] ?? json['skor']);
    final rawRated = json['sudah_rating'] == true ||
        json['is_rated'] == true ||
        rawSkor != null;

    return CustomerOrderModel(
      id: parseInt(json['id']),
      pelangganId: parseInt(json['pelanggan_id']),
      teknisiId: parseNullableInt(json['teknisi_id']),
      unitAcId: parseNullableInt(json['unit_ac_id']),
      layananId: parseInt(json['layanan_id']),
      namaLayanan:
          (json['nama_layanan'] ?? 'Layanan Servis AC').toString().trim(),
      namaTeknisi:
          (rawNamaTeknisi != null && rawNamaTeknisi.isNotEmpty)
              ? rawNamaTeknisi
              : null,
      lokasiLat: parseDouble(json['lokasi_lat']),
      lokasiLng: parseDouble(json['lokasi_lng']),
      alamatDetail: (json['alamat_detail'] ?? '-').toString().trim(),
      jadwal: (json['jadwal'] ?? '').toString().trim(),
      status: (json['status'] ?? 'menunggu_teknisi').toString().trim(),
      metodePembayaran:
          (rawMetode != null && rawMetode.isNotEmpty) ? rawMetode : null,
      biayaUtama: parseDouble(json['biaya_utama']),
      biayaTambahanTotal: parseDouble(json['biaya_tambahan_total']),
      biayaFinal: parseDouble(json['biaya_final']),
      createdAt: json['created_at']?.toString(),
      statusPembayaran:
          (rawStatusBayar != null && rawStatusBayar.isNotEmpty)
              ? rawStatusBayar
              : null,
      transactionId:
          (rawTrxId != null && rawTrxId.isNotEmpty) ? rawTrxId : null,
      isRated: rawRated,
      ratingSkor: rawSkor,
      ratingUlasan: json['ulasan']?.toString(),
    );
  }

  CustomerOrderModel copyWith({
    int? id,
    int? pelangganId,
    int? teknisiId,
    int? unitAcId,
    int? layananId,
    String? namaLayanan,
    String? namaTeknisi,
    double? lokasiLat,
    double? lokasiLng,
    String? alamatDetail,
    String? jadwal,
    String? status,
    String? metodePembayaran,
    double? biayaUtama,
    double? biayaTambahanTotal,
    double? biayaFinal,
    String? createdAt,
    String? statusPembayaran,
    String? transactionId,
    bool? isRated,
    int? ratingSkor,
    String? ratingUlasan,
  }) {
    return CustomerOrderModel(
      id: id ?? this.id,
      pelangganId: pelangganId ?? this.pelangganId,
      teknisiId: teknisiId ?? this.teknisiId,
      unitAcId: unitAcId ?? this.unitAcId,
      layananId: layananId ?? this.layananId,
      namaLayanan: namaLayanan ?? this.namaLayanan,
      namaTeknisi: namaTeknisi ?? this.namaTeknisi,
      lokasiLat: lokasiLat ?? this.lokasiLat,
      lokasiLng: lokasiLng ?? this.lokasiLng,
      alamatDetail: alamatDetail ?? this.alamatDetail,
      jadwal: jadwal ?? this.jadwal,
      status: status ?? this.status,
      metodePembayaran: metodePembayaran ?? this.metodePembayaran,
      biayaUtama: biayaUtama ?? this.biayaUtama,
      biayaTambahanTotal: biayaTambahanTotal ?? this.biayaTambahanTotal,
      biayaFinal: biayaFinal ?? this.biayaFinal,
      createdAt: createdAt ?? this.createdAt,
      statusPembayaran: statusPembayaran ?? this.statusPembayaran,
      transactionId: transactionId ?? this.transactionId,
      isRated: isRated ?? this.isRated,
      ratingSkor: ratingSkor ?? this.ratingSkor,
      ratingUlasan: ratingUlasan ?? this.ratingUlasan,
    );
  }

  String get orderCode => '#ORD-$id';

  bool get isCompleted => status == 'selesai';
  bool get isCancelled => status == 'dibatalkan';
  bool get isHistory => isCompleted || isCancelled;
  bool get isActive => !isHistory;

  bool get isPaid {
    final s = (statusPembayaran ?? '').toLowerCase();
    return s == 'settlement' || s == 'lunas' || s == 'sudah_dibayar';
  }

  String get statusDisplayLabel {
    switch (status) {
      case 'menunggu_teknisi':
        return 'Menunggu Teknisi';
      case 'diterima':
        return 'Teknisi Diterima';
      case 'menuju_lokasi':
        return 'Menuju Lokasi';
      case 'dikerjakan':
        return 'Sedang Dikerjakan';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  Color get statusBadgeBg {
    switch (status) {
      case 'menunggu_teknisi':
        return const Color(0xFFFEF3C7);
      case 'diterima':
      case 'menuju_lokasi':
        return const Color(0xFFE0F2FE);
      case 'dikerjakan':
        return const Color(0xFFEDE9FE);
      case 'selesai':
        return const Color(0xFFDCFCE7);
      case 'dibatalkan':
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFF1F5F9);
    }
  }

  Color get statusBadgeText {
    switch (status) {
      case 'menunggu_teknisi':
        return const Color(0xFFB45309);
      case 'diterima':
      case 'menuju_lokasi':
        return const Color(0xFF0369A1);
      case 'dikerjakan':
        return const Color(0xFF6D28D9);
      case 'selesai':
        return const Color(0xFF15803D);
      case 'dibatalkan':
        return const Color(0xFFB91C1C);
      default:
        return const Color(0xFF334155);
    }
  }

  String get formattedBiayaUtama => formatRupiah(biayaUtama);
  String get formattedBiayaTambahan => formatRupiah(biayaTambahanTotal);
  String get formattedBiayaFinal => formatRupiah(biayaFinal);

  String get formattedJadwal {
    final parsed = DateTime.tryParse(jadwal.replaceFirst(' ', 'T'));
    if (parsed == null) {
      return jadwal.isNotEmpty ? jadwal : '-';
    }
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final dd = parsed.day.toString().padLeft(2, '0');
    final mon = months[parsed.month - 1];
    final hh = parsed.hour.toString().padLeft(2, '0');
    final mm = parsed.minute.toString().padLeft(2, '0');
    return '$dd $mon ${parsed.year} • $hh:$mm WIB';
  }

  static String formatRupiah(double amount) {
    final intVal = amount.round();
    final isNegative = intVal < 0;
    final digits = intVal.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final posFromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buffer.write('.');
      }
    }
    return '${isNegative ? '-' : ''}Rp ${buffer.toString()}';
  }
}
