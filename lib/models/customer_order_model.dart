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
  final String? jenisAc;
  final String? merek;
  final String? kapasitasPk;
  final int? jumlahTeknisiSiaga;
  final double? jarakTerdekatKm;
  final String? estimasiEta;
  final double? radiusBroadcastKm;
  final String? statusPencarian;
  final String? teknisiTerdekatNama;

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
    this.jenisAc,
    this.merek,
    this.kapasitasPk,
    this.jumlahTeknisiSiaga,
    this.jarakTerdekatKm,
    this.estimasiEta,
    this.radiusBroadcastKm,
    this.statusPencarian,
    this.teknisiTerdekatNama,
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

    final Map<String, dynamic>? pembayaranMap =
        json['pembayaran'] is Map<String, dynamic>
            ? json['pembayaran'] as Map<String, dynamic>
            : (json['pembayaran'] is Map
                ? Map<String, dynamic>.from(json['pembayaran'] as Map)
                : (json['payment'] is Map<String, dynamic>
                    ? json['payment'] as Map<String, dynamic>
                    : (json['payment'] is Map
                        ? Map<String, dynamic>.from(json['payment'] as Map)
                        : null)));

    final rawNamaTeknisi = json['nama_teknisi']?.toString().trim();
    final rawMetode =
        (json['metode_pembayaran'] ?? pembayaranMap?['metode'])
            ?.toString()
            .trim();
    final rawStatusBayar = (json['status_pembayaran'] ??
            json['payment_status'] ??
            pembayaranMap?['status'])
        ?.toString()
        .trim();
    final rawTrxId =
        (json['transaction_id'] ?? pembayaranMap?['transaction_id'])
            ?.toString()
            .trim();
    final Map<String, dynamic>? ratingMap =
        json['rating'] is Map<String, dynamic>
            ? json['rating'] as Map<String, dynamic>
            : (json['rating'] is Map
                ? Map<String, dynamic>.from(json['rating'] as Map)
                : null);
    final rawSkor = parseNullableInt(
      json['rating_skor'] ?? json['skor'] ?? ratingMap?['skor'],
    );
    final rawRated = json['sudah_dinilai'] == true ||
        json['sudah_rating'] == true ||
        json['is_rated'] == true ||
        rawSkor != null;
    final rawUlasan = (json['ulasan'] ?? ratingMap?['ulasan'])?.toString();
    final rawJenisAc = json['jenis_ac']?.toString().trim();
    final rawMerek = json['merek']?.toString().trim();
    final rawKapasitasPk = json['kapasitas_pk']?.toString().trim();
    final parsedBiayaUtama = parseDouble(
      json['biaya_utama'] ?? json['harga_layanan'],
    );
    final parsedBiayaFinal = parseDouble(
      json['biaya_final'] ?? json['estimasi_biaya'] ?? json['biaya_utama'] ?? json['harga_layanan'],
    );

    double? parseNullableDouble(dynamic v) {
      if (v == null) return null;
      double? parsed;
      if (v is num) {
        parsed = v.toDouble();
      } else {
        parsed = double.tryParse(v.toString().replaceAll(',', '').trim());
      }
      if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
      return parsed;
    }

    final Map<String, dynamic>? broadcastMap =
        json['broadcast_info'] is Map<String, dynamic>
            ? json['broadcast_info'] as Map<String, dynamic>
            : (json['broadcast_info'] is Map
                ? Map<String, dynamic>.from(json['broadcast_info'] as Map)
                : null);

    final dynamic rawNearestList =
        json['teknisi_terdekat'] ?? broadcastMap?['teknisi_terdekat'];
    Map<String, dynamic>? firstNearestMap;
    if (rawNearestList is List && rawNearestList.isNotEmpty) {
      final first = rawNearestList.first;
      if (first is Map<String, dynamic>) {
        firstNearestMap = first;
      } else if (first is Map) {
        firstNearestMap = Map<String, dynamic>.from(first);
      }
    } else if (rawNearestList is Map<String, dynamic>) {
      firstNearestMap = rawNearestList;
    } else if (rawNearestList is Map) {
      firstNearestMap = Map<String, dynamic>.from(rawNearestList);
    }

    final parsedSiaga = parseNullableInt(
      json['jumlah_teknisi_siaga'] ?? broadcastMap?['jumlah_teknisi_siaga'],
    );
    final rawJarakTerdekat = parseNullableDouble(
      json['jarak_terdekat_km'] ??
          broadcastMap?['jarak_terdekat_km'] ??
          json['jarak_km'] ??
          firstNearestMap?['jarak_km'],
    );
    final parsedJarakTerdekat =
        (rawJarakTerdekat != null && rawJarakTerdekat >= 0)
            ? rawJarakTerdekat
            : null;
    final rawEta = (json['estimasi_eta'] ??
            broadcastMap?['estimasi_eta'] ??
            firstNearestMap?['estimasi_eta'])
        ?.toString()
        .trim();
    final rawRadiusKm = parseNullableDouble(
      json['radius_broadcast_km'] ?? broadcastMap?['radius_km'],
    );
    final parsedRadiusKm =
        (rawRadiusKm != null && rawRadiusKm > 0) ? rawRadiusKm : null;
    final rawStatusPencarian =
        (json['status_pencarian'] ?? broadcastMap?['status_pencarian'])
            ?.toString()
            .trim();
    final rawNearestName = firstNearestMap?['nama']?.toString().trim();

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
      biayaUtama: parsedBiayaUtama,
      biayaTambahanTotal: parseDouble(json['biaya_tambahan_total']),
      biayaFinal: parsedBiayaFinal,
      createdAt: json['created_at']?.toString(),
      statusPembayaran:
          (rawStatusBayar != null && rawStatusBayar.isNotEmpty)
              ? rawStatusBayar
              : null,
      transactionId:
          (rawTrxId != null && rawTrxId.isNotEmpty) ? rawTrxId : null,
      isRated: rawRated,
      ratingSkor: rawSkor,
      ratingUlasan: rawUlasan,
      jenisAc:
          (rawJenisAc != null && rawJenisAc.isNotEmpty) ? rawJenisAc : null,
      merek: (rawMerek != null && rawMerek.isNotEmpty) ? rawMerek : null,
      kapasitasPk: (rawKapasitasPk != null && rawKapasitasPk.isNotEmpty)
          ? rawKapasitasPk
          : null,
      jumlahTeknisiSiaga: parsedSiaga,
      jarakTerdekatKm: parsedJarakTerdekat,
      estimasiEta: (rawEta != null && rawEta.isNotEmpty) ? rawEta : null,
      radiusBroadcastKm: parsedRadiusKm,
      statusPencarian:
          (rawStatusPencarian != null && rawStatusPencarian.isNotEmpty)
              ? rawStatusPencarian
              : null,
      teknisiTerdekatNama:
          (rawNearestName != null && rawNearestName.isNotEmpty)
              ? rawNearestName
              : null,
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
      jenisAc: jenisAc,
      merek: merek,
      kapasitasPk: kapasitasPk,
      jumlahTeknisiSiaga: jumlahTeknisiSiaga,
      jarakTerdekatKm: jarakTerdekatKm,
      estimasiEta: estimasiEta,
      radiusBroadcastKm: radiusBroadcastKm,
      statusPencarian: statusPencarian,
      teknisiTerdekatNama: teknisiTerdekatNama,
    );
  }

  String get waitingBroadcastSubtitle {
    if (namaTeknisi != null && namaTeknisi!.isNotEmpty) {
      return 'Teknisi: $namaTeknisi';
    }
    if (normalizedStatus == 'menunggu_teknisi') {
      if (jumlahTeknisiSiaga != null && jumlahTeknisiSiaga! > 0) {
        if (jarakTerdekatKm != null) {
          final etaPart =
              (estimasiEta != null && estimasiEta!.isNotEmpty)
                  ? ', $estimasiEta'
                  : '';
          return 'Mencari teknisi terdekat • $jumlahTeknisiSiaga siaga (terdekat ${jarakTerdekatKm!.toStringAsFixed(1)} km$etaPart)';
        }
        return 'Menyebarkan pesanan ke $jumlahTeknisiSiaga teknisi online terdekat';
      }
      if (statusPencarian != null && statusPencarian!.isNotEmpty) {
        return statusPencarian!;
      }
      final r = (radiusBroadcastKm ?? 10).toStringAsFixed(0);
      return 'Mencari teknisi online terdekat (radius $r km)';
    }
    return 'Menunggu teknisi menerima pesanan';
  }

  String get waitingBroadcastDetailText {
    if (namaTeknisi != null && namaTeknisi!.isNotEmpty) {
      return namaTeknisi!;
    }
    if (normalizedStatus == 'menunggu_teknisi') {
      final base = (statusPencarian != null && statusPencarian!.isNotEmpty)
          ? statusPencarian!
          : waitingBroadcastSubtitle;
      if (teknisiTerdekatNama != null &&
          teknisiTerdekatNama!.isNotEmpty &&
          !base.contains(teknisiTerdekatNama!)) {
        return '$base (Terdekat: $teknisiTerdekatNama)';
      }
      return base;
    }
    return waitingBroadcastSubtitle;
  }

  String get unitAcLabel =>
      [jenisAc, merek, kapasitasPk]
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .join(' • ');

  String get orderCode => '#ORD-$id';

  String get normalizedStatus => status.trim().toLowerCase();

  bool get isCompleted => normalizedStatus == 'selesai';
  bool get isCancelled => normalizedStatus == 'dibatalkan';
  bool get isHistory => isCancelled || (isCompleted && isPaid);
  bool get isActive => !isHistory;

  bool get isPaid {
    final s = (statusPembayaran ?? '').trim().toLowerCase();
    return s == 'settlement' ||
        s == 'paid' ||
        s == 'lunas' ||
        s == 'sudah_dibayar';
  }

  String get statusDisplayLabel {
    switch (normalizedStatus) {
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
    switch (normalizedStatus) {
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
    switch (normalizedStatus) {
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
    final raw = jadwal.trim();
    final parsed = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
    if (parsed == null) {
      return raw.isNotEmpty ? raw : '-';
    }
    final local = parsed.toLocal();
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
    final dd = local.day.toString().padLeft(2, '0');
    final mon = months[local.month - 1];
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$dd $mon ${local.year} • $hh:$mm WIB';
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
