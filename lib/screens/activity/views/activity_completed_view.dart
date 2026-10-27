import 'package:flutter/material.dart';
import '../../../models/activity_order_model.dart';
import '../widgets/before_after_photo_card.dart';
import '../widgets/cryo_telemetry_card.dart';
import '../widgets/rating_tip_section.dart';

class ActivityCompletedView extends StatelessWidget {
  final ActivityOrderModel order;
  final VoidCallback onCompleteAndReview;
  final void Function(int rating, int tipAmount)? onProceedToPayment;
  final VoidCallback? onChatTap;
  final VoidCallback? onPolicyTap;

  const ActivityCompletedView({
    super.key,
    required this.order,
    required this.onCompleteAndReview,
    this.onProceedToPayment,
    this.onChatTap,
    this.onPolicyTap,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        children: [
          // 1. Order Code Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x080F172A),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.circle,
                  size: 8,
                  color: Color(0xFF16A34A),
                ),
                const SizedBox(width: 8),
                Text(
                  'ORDER ${order.orderCode}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 2. Big Green Celebration Checkmark Circle
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: Color(0xFF059669),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x33059669),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 40,
              ),
            ),
          ),

          const SizedBox(height: 12),

          // 3. Servis Selesai Title & Description
          const Text(
            'Servis Selesai',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Teknisi telah merampungkan perawatan menyeluruh. Silakan periksa hasil uji dingin di bawah ini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: Color(0xFF64748B),
                height: 1.4,
              ),
            ),
          ),

          const SizedBox(height: 18),

          // 4. Cryo-Telemetry Digital Card
          CryoTelemetryCard(telemetry: order.telemetry),

          const SizedBox(height: 14),

          // 5. Bukti Pekerjaan (Before / After) Photos
          const BeforeAfterPhotoCard(
            isCompleted: true,
            title: 'Bukti Pekerjaan (Before / After)',
            subtitle: 'Evaporator Unit',
          ),

          const SizedBox(height: 14),

          // 6. ACPair Guard Aktif Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF005D9E),
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x20005D9E),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Row(
                        children: const [
                          Icon(
                            Icons.verified_user_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'ACPair Guard Aktif',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        '30 Hari Perlindungan',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Klaim bebas biaya jika AC kembali menetes, kurang dingin, atau timbul bau dalam waktu 30 hari ke depan langsung dari riwayat transaksi.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFFE0F2FE),
                    height: 1.35,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(color: Color(0x33FFFFFF), height: 1),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Flexible(
                      child: Text(
                        'Masa Garansi: Hingga 24 Nov 2025',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFFBAE6FD),
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: onPolicyTap,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Text(
                            'Ketentuan Polis',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              size: 14, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 7. Rating, Tips & Review Section
          RatingTipSection(
            order: order,
            onChatTap: onChatTap,
            onCompleteAndReview: onCompleteAndReview,
            onProceedToPayment: onProceedToPayment,
          ),
        ],
      ),
    );
  }
}
