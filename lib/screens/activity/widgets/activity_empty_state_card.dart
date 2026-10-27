import 'package:flutter/material.dart';

class ActivityEmptyStateCard extends StatelessWidget {
  final VoidCallback? onBookServiceTap;

  const ActivityEmptyStateCard({
    super.key,
    this.onBookServiceTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Box Ilustrasi AC & Udara Bersih (Foto 2)
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: const Color(0xFFE6F3FD),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // AC Unit Box
                Container(
                  width: 58,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0077B6),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x200077B6),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 3,
                        height: 14,
                        decoration: BoxDecoration(
                          color: Colors.white70,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.cyclone_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 4,
                        height: 4,
                        decoration: const BoxDecoration(
                          color: Color(0xFF38BDF8),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ),

                // Breeze & Checkmark icon underneath
                Positioned(
                  bottom: 14,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.air_rounded,
                        size: 13,
                        color: const Color(0xFF0284C7).withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 3),
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Color(0xFF0077B6),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 10,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(
                        Icons.air_rounded,
                        size: 13,
                        color: const Color(0xFF0284C7).withValues(alpha: 0.7),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // 2. Headline
          const Text(
            'Tidak Ada Servis Berlangsung',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
              letterSpacing: -0.2,
            ),
          ),

          const SizedBox(height: 8),

          // 3. Subtitle
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Semua pendingin ruangan Anda saat ini dalam kondisi terpantau optimal dan tidak memiliki tiket servis aktif.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
                height: 1.45,
              ),
            ),
          ),

          if (onBookServiceTap != null) ...[
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onBookServiceTap,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Pesan Servis Sekarang'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF005D9E),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
