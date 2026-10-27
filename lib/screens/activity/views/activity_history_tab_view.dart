import 'package:flutter/material.dart';
import '../../../models/activity_history_model.dart';
import '../widgets/activity_unit_filter_chips.dart';
import '../widgets/history_service_card.dart';

class ActivityHistoryTabView extends StatelessWidget {
  final List<ActivityHistoryItem> items;
  final List<String> unitFilters;
  final String selectedUnit;
  final bool isSortNewest;
  final ValueChanged<String> onSelectUnit;
  final VoidCallback onToggleSort;
  final ValueChanged<ActivityHistoryItem> onReorder;
  final ValueChanged<ActivityHistoryItem>? onCardTap;

  const ActivityHistoryTabView({
    super.key,
    required this.items,
    required this.unitFilters,
    required this.selectedUnit,
    required this.isSortNewest,
    required this.onSelectUnit,
    required this.onToggleSort,
    required this.onReorder,
    this.onCardTap,
  });

  @override
  Widget build(BuildContext context) {
    // Filter items based on selected unit
    final filtered = selectedUnit == 'Semua Unit'
        ? items
        : items.where((it) => it.unitName.contains(selectedUnit.split(' ')[0]) || it.unitName == selectedUnit).toList();

    // Sort items
    final sorted = List<ActivityHistoryItem>.from(filtered);
    if (isSortNewest) {
      sorted.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    } else {
      sorted.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    }

    return Column(
      children: [
        // 1. Horizontal Unit Filter Chips (Foto 1)
        const SizedBox(height: 8),
        ActivityUnitFilterChips(
          units: unitFilters,
          selectedUnit: selectedUnit,
          onSelectUnit: onSelectUnit,
        ),

        const SizedBox(height: 14),

        // 2. Subheader: Riwayat Servis (3 Selesai) & Urutkan Terkini
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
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
                        'Riwayat Servis',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2EDFB),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${sorted.length} Selesai',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF005D9E),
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isSortNewest ? 'Urutkan Terkini' : 'Urutkan Terlama',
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
        ),

        const SizedBox(height: 10),

        // 3. List of History Service Cards (Foto 1)
        Expanded(
          child: sorted.isEmpty
              ? _buildEmptyFilteredState()
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  itemCount: sorted.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = sorted[index];
                    return HistoryServiceCard(
                      item: item,
                      onReorderTap: () => onReorder(item),
                      onCardTap: onCardTap != null ? () => onCardTap!(item) : null,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyFilteredState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(
              Icons.search_off_rounded,
              size: 48,
              color: Color(0xFF94A3B8),
            ),
            SizedBox(height: 12),
            Text(
              'Belum ada riwayat untuk unit ini',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
