import 'package:flutter/material.dart';
import '../../../models/home_content_models.dart';
import '../../../models/activity_history_model.dart';
import '../../../models/activity_order_model.dart';
import '../widgets/active_order_card.dart';
import '../widgets/activity_unit_filter_chips.dart';
import '../widgets/history_service_card.dart';

class ActivityAllTabView extends StatelessWidget {
  final bool hasActiveOrder;
  final ActiveOrderModel? activeOrder;
  final ActivityOrderState currentStage;
  final List<ActivityHistoryItem> historyItems;
  final List<String> unitFilters;
  final String selectedUnit;
  final bool isSortNewest;
  final ValueChanged<String> onSelectUnit;
  final VoidCallback onToggleSort;
  final VoidCallback onTrackFullTap;
  final ValueChanged<ActivityHistoryItem> onReorder;
  final VoidCallback? onChatTap;
  final VoidCallback? onCallTap;

  const ActivityAllTabView({
    super.key,
    required this.hasActiveOrder,
    this.activeOrder,
    this.currentStage = ActivityOrderState.enRoute,
    required this.historyItems,
    required this.unitFilters,
    required this.selectedUnit,
    required this.isSortNewest,
    required this.onSelectUnit,
    required this.onToggleSort,
    required this.onTrackFullTap,
    required this.onReorder,
    this.onChatTap,
    this.onCallTap,
  });

  @override
  Widget build(BuildContext context) {
    // Filter history based on selected unit
    final filtered = selectedUnit == 'Semua Unit'
        ? historyItems
        : historyItems.where((it) => it.unitName.contains(selectedUnit.split(' ')[0]) || it.unitName == selectedUnit).toList();

    // Sort history
    final sorted = List<ActivityHistoryItem>.from(filtered);
    if (isSortNewest) {
      sorted.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    } else {
      sorted.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    }

    return Column(
      children: [
        // 1. Horizontal Unit Filter Chips
        const SizedBox(height: 8),
        ActivityUnitFilterChips(
          units: unitFilters,
          selectedUnit: selectedUnit,
          onSelectUnit: onSelectUnit,
        ),

        const SizedBox(height: 10),

        // 2. Scrollable content combining Active Order & History
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              // --- SECTION 1: PESANAN BERJALAN (JIKA ADA) ---
              if (hasActiveOrder && activeOrder != null) ...[
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF16A34A),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Pesanan Berlangsung',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        '1 Aktif',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ActiveOrderCard(
                  activeOrder: activeOrder!,
                  currentStage: currentStage,
                  onTrackFullTap: onTrackFullTap,
                  onChatTap: onChatTap,
                  onCallTap: onCallTap,
                ),
                const SizedBox(height: 24),
              ],

              // --- SECTION 2: RIWAYAT SERVIS SELESAI ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Riwayat Servis Selesai',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${sorted.length}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: onToggleSort,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isSortNewest ? 'Terkini' : 'Terlama',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0077C8),
                            ),
                          ),
                          const SizedBox(width: 3),
                          Icon(
                            isSortNewest
                                ? Icons.keyboard_arrow_down_rounded
                                : Icons.keyboard_arrow_up_rounded,
                            size: 15,
                            color: const Color(0xFF0077C8),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              if (sorted.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Center(
                    child: Text(
                      'Tidak ada riwayat servis untuk unit ini.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ),
                )
              else
                ...sorted.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: HistoryServiceCard(
                      item: item,
                      onReorderTap: () => onReorder(item),
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }
}
