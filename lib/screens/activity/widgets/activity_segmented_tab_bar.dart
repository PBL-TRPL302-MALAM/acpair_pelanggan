import 'package:flutter/material.dart';

class ActivitySegmentedTabBar extends StatelessWidget {
  final int selectedIndex;
  final int inProcessCount;
  final int historyCount;
  final ValueChanged<int> onTabSelected;

  const ActivitySegmentedTabBar({
    super.key,
    required this.selectedIndex,
    this.inProcessCount = 0,
    this.historyCount = 0,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF3F9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE2E8F0).withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        children: [
          // 1. Tab Dalam Proses
          Expanded(
            child: _buildSegmentItem(
              index: 0,
              title: 'Dalam Proses',
              badgeCount: inProcessCount,
              showBadge: true,
            ),
          ),

          // 2. Tab Riwayat
          Expanded(
            child: _buildSegmentItem(
              index: 1,
              title: 'Riwayat',
              badgeCount: historyCount,
              showBadge: selectedIndex != 1, // Foto 1 menunjukkan 'Riwayat' bersih saat aktif, Foto 2 'Riwayat 14'
            ),
          ),

          // 3. Tab Semua
          Expanded(
            child: _buildSegmentItem(
              index: 2,
              title: 'Semua',
              badgeCount: 0,
              showBadge: false,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentItem({
    required int index,
    required String title,
    required int badgeCount,
    required bool showBadge,
  }) {
    final isSelected = selectedIndex == index;

    return GestureDetector(
      onTap: () => onTabSelected(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected
                        ? const Color(0xFF0066B2)
                        : const Color(0xFF64748B),
                  ),
                ),
                if (showBadge) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFE3F0FF)
                          : const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? const Color(0xFF0077C8)
                            : const Color(0xFF475569),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
