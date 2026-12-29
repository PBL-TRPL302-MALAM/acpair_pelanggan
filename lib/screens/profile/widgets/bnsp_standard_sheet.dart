import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/app_modal_sheet.dart';

class BnspStandardSheet extends StatelessWidget {
  const BnspStandardSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          const AppModalHeader(
            title: 'Standar SOP Teknisi BNSP',
            subtitle: 'Jaminan kualitas kerja resmi ACPair',
            icon: Icons.verified_rounded,
          ),

          const SizedBox(height: 14),

          // BNSP Certification Badge (solid clean tint, no gradient)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.workspace_premium_rounded,
                  color: Color(0xFFFDE047),
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Mitra Teknisi Bersertifikat BNSP',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'Badan Nasional Sertifikasi Profesi • Standar Kompetensi Nasional',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFFE0F2FE),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 4 SOP Pillars
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _buildPillarTile(
                    number: '1',
                    title: 'Uji Tekanan & Ampere Akurat',
                    desc:
                        'Pengukuran manifold gauge R32/R410A dan tang ampere untuk deteksi akurat sebelum tindakan.',
                    icon: Icons.speed_rounded,
                  ),
                  const SizedBox(height: 10),
                  _buildPillarTile(
                    number: '2',
                    title: 'Pembersihan Jet Pump Aman Sirip',
                    desc:
                        'Tekanan semprot air terkontrol agar evaporator dan blower bersih tanpa membengkokkan sirip aluminium.',
                    icon: Icons.water_drop_rounded,
                  ),
                  const SizedBox(height: 10),
                  _buildPillarTile(
                    number: '3',
                    title: 'Proteksi Ruangan & Anti Cipratan',
                    desc:
                        'Pemasangan talang air plastik khusus dan cover lantai agar dinding serta perabot rumah tetap bersih.',
                    icon: Icons.shield_rounded,
                  ),
                  const SizedBox(height: 10),
                  _buildPillarTile(
                    number: '4',
                    title: 'Transparansi Tarif Tanpa Biaya Siluman',
                    desc:
                        'Semua rincian biaya disetujui pelanggan terlebih dahulu sesuai tarif resmi aplikasi.',
                    icon: Icons.price_check_rounded,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF005D9E),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Mengerti, Terima Kasih'),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildPillarTile({
    required String number,
    required String title,
    required String desc,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF0077C8), size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
