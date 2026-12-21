import '../config/api_config.dart';
import 'customer_order_model.dart';

class TemuanTambahanModel {
  final int id;
  final int orderId;
  final int? teknisiId;
  final String deskripsi;
  final String? fotoPath;
  final double estimasiBiaya;
  final String statusApproval;
  final String statusPembayaran;
  final String? createdAt;

  const TemuanTambahanModel({
    required this.id,
    required this.orderId,
    this.teknisiId,
    required this.deskripsi,
    this.fotoPath,
    required this.estimasiBiaya,
    required this.statusApproval,
    this.statusPembayaran = 'belum_dibayar',
    this.createdAt,
  });

  factory TemuanTambahanModel.fromJson(Map<String, dynamic> json) {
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

    final rawFoto = json['foto_path']?.toString().trim();
    final resolvedFoto =
        (rawFoto != null &&
            rawFoto.isNotEmpty &&
            rawFoto.toLowerCase() != 'null')
        ? ApiConfig.resolveUrl(rawFoto)
        : null;

    return TemuanTambahanModel(
      id: parseInt(json['id']),
      orderId: parseInt(json['order_id']),
      teknisiId: parseNullableInt(json['teknisi_id']),
      deskripsi: (json['deskripsi'] ?? '').toString().trim(),
      fotoPath: resolvedFoto,
      estimasiBiaya: parseDouble(json['estimasi_biaya']),
      statusApproval:
          (json['status_approval'] ?? 'menunggu').toString().trim(),
      statusPembayaran:
          (json['status_pembayaran'] ?? 'belum_dibayar').toString().trim(),
      createdAt: json['created_at']?.toString(),
    );
  }

  bool get isMenunggu => statusApproval == 'menunggu';
  bool get isDisetujui => statusApproval == 'disetujui';
  bool get isDitolak => statusApproval == 'ditolak';

  String get formattedEstimasiBiaya =>
      CustomerOrderModel.formatRupiah(estimasiBiaya);

  TemuanTambahanModel copyWith({
    int? id,
    int? orderId,
    int? teknisiId,
    String? deskripsi,
    String? fotoPath,
    double? estimasiBiaya,
    String? statusApproval,
    String? statusPembayaran,
    String? createdAt,
  }) {
    return TemuanTambahanModel(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      teknisiId: teknisiId ?? this.teknisiId,
      deskripsi: deskripsi ?? this.deskripsi,
      fotoPath: fotoPath ?? this.fotoPath,
      estimasiBiaya: estimasiBiaya ?? this.estimasiBiaya,
      statusApproval: statusApproval ?? this.statusApproval,
      statusPembayaran: statusPembayaran ?? this.statusPembayaran,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
