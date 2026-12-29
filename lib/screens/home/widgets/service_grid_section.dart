import 'package:flutter/material.dart';
import '../../../models/layanan_model.dart';
import '../../../theme/app_colors.dart';

class ServiceGridSection extends StatelessWidget {
  final List<LayananModel> layananList;
  final int maxItems;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final Function(LayananModel layanan)? onLayananTap;
  final VoidCallback? onPilihJadwalkanTap;

  const ServiceGridSection({
    super.key,
    required this.layananList,
    this.maxItems = 4,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.onLayananTap,
    this.onPilihJadwalkanTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 17,
                    color: AppColors.textHeadline,
                  ),
                  children: [
                    TextSpan(
                      text: 'Pilih Layanan ',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    TextSpan(
                      text: '(Katalog Lengkap)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: onPilihJadwalkanTap,
              borderRadius: BorderRadius.circular(8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text(
                    'Pilih & Jadwalkan',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  SizedBox(width: 2),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: Color(0xFF64748B),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Dynamic Body: Loading / Error / Empty / Row Data
        if (isLoading)
          _buildLoadingState()
        else if (errorMessage != null)
          _buildErrorState()
        else if (layananList.isEmpty)
          _buildEmptyState()
        else
          _buildLayananRow(),
      ],
    );
  }

  Widget _buildLoadingState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
              strokeWidth: 2.6,
              color: AppColors.primaryBlue,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Memuat katalog layanan...',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSubtitle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Color(0xFFFEF2F2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.error,
              size: 22,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Gagal Memuat Layanan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textHeadline,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            errorMessage ?? 'Terjadi kesalahan saat menghubungi server.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSubtitle,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text(
              'Coba Lagi',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(
            Icons.ac_unit_rounded,
            size: 28,
            color: AppColors.textMuted,
          ),
          SizedBox(height: 8),
          Text(
            'Paket layanan belum tersedia.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSubtitle,
            ),
          ),
        ],
      ),
    );
  }

  /// Menghasilkan label singkat (1-2 kata) dari nama layanan lengkap
  static String getShortLabel(String fullName) {
    final lower = fullName.toLowerCase();
    if (lower.contains('cuci')) return 'Cuci AC';
    if (lower.contains('perbaikan') || lower.contains('rusak')) return 'Perbaikan AC';
    if (lower.contains('bongkar') || lower.contains('pasang')) return 'Bongkar Pasang';
    if (lower.contains('freon') || lower.contains('isi')) return 'Tambah Freon';
    if (lower.contains('overhaul')) return 'Overhaul AC';
    if (lower.contains('perawatan') || lower.contains('maintenance')) return 'Perawatan AC';

    final words = fullName.trim().split(RegExp(r'\s+'));
    if (words.length <= 2) return fullName.trim();
    return '${words[0]} ${words[1]}';
  }

  Widget _buildLayananRow() {
    final displayedList =
        maxItems > 0 ? layananList.take(maxItems).toList() : layananList.take(4).toList();

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: displayedList.map((item) {
        final style = kategoriStyle(item.kategori);
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: InkWell(
              onTap: () => onLayananTap?.call(item),
              borderRadius: BorderRadius.circular(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Kotak Ikon Berlatar Warna Lembut (radius ~16)
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: style.backgroundColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: style.accentColor.withValues(alpha: 0.15),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: style.accentColor.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        style.icon,
                        color: style.accentColor,
                        size: 28,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Label Singkat (1–2 kata)
                  Text(
                    getShortLabel(item.nama),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textHeadline,
                      height: 1.25,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
