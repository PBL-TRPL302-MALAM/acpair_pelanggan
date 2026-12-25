import 'package:flutter/material.dart';
import '../../../models/home_content_models.dart';
import '../../../models/activity_order_model.dart';
import '../widgets/active_order_card.dart';
import '../widgets/activity_empty_state_card.dart';

class ActivityInProcessTabView extends StatelessWidget {
  final bool hasActiveOrder;
  final ActiveOrderModel? activeOrder;
  final ActivityOrderState currentStage;
  final VoidCallback onTrackFullTap;
  final VoidCallback onBookServiceTap;
  final VoidCallback? onChatTap;
  final VoidCallback? onCallTap;
  final VoidCallback? onCancelOrder;

  const ActivityInProcessTabView({
    super.key,
    required this.hasActiveOrder,
    this.activeOrder,
    this.currentStage = ActivityOrderState.enRoute,
    required this.onTrackFullTap,
    required this.onBookServiceTap,
    this.onChatTap,
    this.onCallTap,
    this.onCancelOrder,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!hasActiveOrder || activeOrder == null) ...[
            // Kondisi 1: Tidak Ada Pesanan Berjalan (Foto 2)
            ActivityEmptyStateCard(
              onBookServiceTap: onBookServiceTap,
            ),
          ] else ...[
            // Kondisi 2: Ada Pesanan yang Sedang Berjalan (Request Pengguna)
            ActiveOrderCard(
              activeOrder: activeOrder!,
              currentStage: currentStage,
              onTrackFullTap: onTrackFullTap,
              onChatTap: onChatTap,
              onCallTap: onCallTap,
            ),

            const SizedBox(height: 16),

            // Banner Info Servis Berjalan
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Row(
                children: const [
                  Icon(
                    Icons.verified_user_rounded,
                    color: Color(0xFF16A34A),
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Teknisi ACPair mematuhi protokol SOP keselamatan kerja & garansi 30 hari.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF166534),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (onCancelOrder != null) ...[
              const SizedBox(height: 16),
              Center(
                child: TextButton.icon(
                  onPressed: onCancelOrder,
                  icon: const Icon(
                    Icons.cancel_outlined,
                    size: 15,
                    color: Color(0xFFDC2626),
                  ),
                  label: const Text(
                    'Batalkan Pesanan Ini (Demo)',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFFDC2626),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
