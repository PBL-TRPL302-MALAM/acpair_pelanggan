class UnitAcModel {
  final int id;
  final int pelangganId;
  final String jenisAc;
  final String merek;
  final String kapasitasPk;
  final String catatan;

  const UnitAcModel({
    required this.id,
    required this.pelangganId,
    required this.jenisAc,
    required this.merek,
    required this.kapasitasPk,
    this.catatan = '',
  });

  factory UnitAcModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawPelangganId = json['pelanggan_id'];

    return UnitAcModel(
      id: rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0,
      pelangganId: rawPelangganId is int
          ? rawPelangganId
          : int.tryParse(rawPelangganId?.toString() ?? '') ?? 0,
      jenisAc: (json['jenis_ac'] ?? 'Split Wall').toString().trim(),
      merek: (json['merek'] ?? '-').toString().trim(),
      kapasitasPk: (json['kapasitas_pk'] ?? '-').toString().trim(),
      catatan: (json['catatan'] ?? '').toString().trim(),
    );
  }

  String get displayTitle => '$jenisAc • $merek';

  String get displaySpec => '$merek • $kapasitasPk';

  String get fullLabel => '$jenisAc - $merek ($kapasitasPk)';
}
