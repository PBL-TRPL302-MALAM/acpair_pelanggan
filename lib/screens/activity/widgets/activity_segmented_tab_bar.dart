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
    this.historyCount = 14,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F1FC),
        borderRadius: BorderRadius.circular(16),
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
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? const [
                  BoxShadow(
                    color: Color(0x12005D9E),
                    blurRadius: 8,
                    offset: Offset(0, 2),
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
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected
                        ? const Color(0xFF0077C8)
                        : const Color(0xFF5B6E8C),
                  ),
                ),
                if (showBadge) ...[
                  const SizedBox(width: 5),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFE2EDFB)
                          : const Color(0xFFD6E4F7),
                      shape: BoxShape.circle,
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
