class UnitAcMaintenanceItem {
  final int id;
  final String namaLayanan;
  final String? namaTeknisi;
  final String jadwal;
  final String status;
  final double biayaFinal;
  final String? createdAt;

  const UnitAcMaintenanceItem({
    required this.id,
    required this.namaLayanan,
    this.namaTeknisi,
    required this.jadwal,
    required this.status,
    required this.biayaFinal,
    this.createdAt,
  });

  factory UnitAcMaintenanceItem.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawBiaya = json['biaya_final'];
    return UnitAcMaintenanceItem(
      id: rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0,
      namaLayanan:
          (json['nama_layanan'] ?? 'Layanan Servis AC').toString().trim(),
      namaTeknisi: json['nama_teknisi']?.toString().trim(),
      jadwal: (json['jadwal'] ?? '').toString().trim(),
      status: (json['status'] ?? '').toString().trim(),
      biayaFinal: rawBiaya is num
          ? rawBiaya.toDouble()
          : double.tryParse(rawBiaya?.toString() ?? '') ?? 0.0,
      createdAt: json['created_at']?.toString(),
    );
  }
}

class UnitAcModel {
  final int id;
  final int pelangganId;
  final String jenisAc;
  final String merek;
  final String kapasitasPk;
  final String catatan;
  final int totalServis;
  final String? terakhirServis;
  final List<UnitAcMaintenanceItem> riwayatPerawatan;

  const UnitAcModel({
    required this.id,
    required this.pelangganId,
    required this.jenisAc,
    required this.merek,
    required this.kapasitasPk,
    this.catatan = '',
    this.totalServis = 0,
    this.terakhirServis,
    this.riwayatPerawatan = const [],
  });

  factory UnitAcModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawPelangganId = json['pelanggan_id'];
    final rawTotalServis = json['total_servis'];
    final rawHistory = json['riwayat_perawatan'];
    final List<UnitAcMaintenanceItem> parsedHistory = rawHistory is List
        ? rawHistory
            .whereType<Map>()
            .map(
              (item) => UnitAcMaintenanceItem.fromJson(
                Map<String, dynamic>.from(item),
              ),
            )
            .toList()
        : const [];

    return UnitAcModel(
      id: rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0,
      pelangganId: rawPelangganId is int
          ? rawPelangganId
          : int.tryParse(rawPelangganId?.toString() ?? '') ?? 0,
      jenisAc: (json['jenis_ac'] ?? 'Split Wall').toString().trim(),
      merek: (json['merek'] ?? '-').toString().trim(),
      kapasitasPk: (json['kapasitas_pk'] ?? '-').toString().trim(),
      catatan: (json['catatan'] ?? '').toString().trim(),
      totalServis: rawTotalServis is int
          ? rawTotalServis
          : int.tryParse(rawTotalServis?.toString() ?? '') ?? 0,
      terakhirServis: json['terakhir_servis']?.toString(),
      riwayatPerawatan: parsedHistory,
    );
  }

  String get displayTitle => '$jenisAc • $merek';

  String get displaySpec => '$merek • $kapasitasPk';

  String get fullLabel => '$jenisAc - $merek ($kapasitasPk)';
}
