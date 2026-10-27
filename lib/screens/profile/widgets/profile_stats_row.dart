import 'package:flutter/material.dart';

class ProfileStatsRow extends StatelessWidget {
  final int unitCount;
  final int completedCount;
  final VoidCallback onUnitsTap;
  final VoidCallback onServicesTap;

  const ProfileStatsRow({
    super.key,
    required this.unitCount,
    required this.completedCount,
    required this.onUnitsTap,
    required this.onServicesTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // 1. Unit AC Terdaftar
          Expanded(
            child: _buildStatItem(
              value: '$unitCount Unit',
              label: 'AC Terdaftar',
              icon: Icons.ac_unit_rounded,
              iconColor: const Color(0xFF0077C8),
              iconBgColor: const Color(0xFFEFF6FF),
              onTap: onUnitsTap,
            ),
          ),

          _buildDivider(),

          // 2. Servis Selesai
          Expanded(
            child: _buildStatItem(
              value: '$completedCount Selesai',
              label: 'Riwayat Servis',
              icon: Icons.task_alt_rounded,
              iconColor: const Color(0xFF16A34A),
              iconBgColor: const Color(0xFFDCFCE7),
              onTap: onServicesTap,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required String value,
    required String label,
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 16),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 36,
      color: const Color(0xFFE2E8F0),
    );
  }
}
