import 'package:flutter/material.dart';
import '../../../models/home_content_models.dart';
import '../../../models/activity_order_model.dart';

class ActiveOrderCard extends StatelessWidget {
  final ActiveOrderModel activeOrder;
  final ActivityOrderState currentStage;
  final VoidCallback onTrackFullTap;
  final VoidCallback? onChatTap;
  final VoidCallback? onCallTap;

  const ActiveOrderCard({
    super.key,
    required this.activeOrder,
    this.currentStage = ActivityOrderState.enRoute,
    required this.onTrackFullTap,
    this.onChatTap,
    this.onCallTap,
  });

  String get _stageName {
    switch (currentStage) {
      case ActivityOrderState.enRoute:
        return 'Dalam Perjalanan';
      case ActivityOrderState.arrived:
        return 'Teknisi Sudah Sampai';
      case ActivityOrderState.inProgress:
        return 'Sedang Dikerjakan';
      case ActivityOrderState.completed:
        return 'Servis Selesai';
    }
  }

  Color get _stageColor {
    switch (currentStage) {
      case ActivityOrderState.enRoute:
        return const Color(0xFF16A34A);
      case ActivityOrderState.arrived:
        return const Color(0xFF0077C8);
      case ActivityOrderState.inProgress:
        return const Color(0xFFD97706);
      case ActivityOrderState.completed:
        return const Color(0xFF059669);
    }
  }

  int get _stepIndex {
    switch (currentStage) {
      case ActivityOrderState.enRoute:
        return 1;
      case ActivityOrderState.arrived:
        return 2;
      case ActivityOrderState.inProgress:
        return 2;
      case ActivityOrderState.completed:
        return 3;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10005D9E),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header with live status badge & order ID
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Live status pill
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _stageColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _stageColor.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: _stageColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _stageName,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: _stageColor,
                        ),
                      ),
                    ],
                  ),
                ),

                // Order Code
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '#${activeOrder.orderId}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF334155),
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // 2. Service Title & Details
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activeOrder.serviceTitle,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.room_outlined,
                      size: 14,
                      color: Color(0xFF64748B),
                    ),
                    const SizedBox(width: 4),
                    const Expanded(
                      child: Text(
                        'AC Kamar Utama (1 PK) • Jl. Sudirman No. 42',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 3. Mini Step Progress Tracker
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEDF2F7)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildStepIndicator('Diterima', 0, _stepIndex),
                  _buildStepLine(0, _stepIndex),
                  _buildStepIndicator('Perjalanan', 1, _stepIndex),
                  _buildStepLine(1, _stepIndex),
                  _buildStepIndicator('Pengerjaan', 2, _stepIndex),
                  _buildStepLine(2, _stepIndex),
                  _buildStepIndicator('Selesai', 3, _stepIndex),
                ],
              ),
            ),
          ),

          // 4. Technician Row & ETA
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Row(
              children: [
                // Avatar
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'icon/technician_avatar.jpg',
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 44,
                      height: 44,
                      color: const Color(0xFF0077C8),
                      child: const Icon(
                        Icons.person_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Name & plate
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activeOrder.technicianName,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 13,
                            color: Color(0xFFF59E0B),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${activeOrder.technicianRating}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            width: 3,
                            height: 3,
                            decoration: const BoxDecoration(
                              color: Color(0xFF94A3B8),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              activeOrder.vehiclePlate,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ETA Box
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${activeOrder.etaMinutes} Mnt',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF005D9E),
                        ),
                      ),
                      const Text(
                        '1.4 km',
                        style: TextStyle(
                          fontSize: 9.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 5. Action Buttons (Lacak Penuh & Chat)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                // Quick Call
                if (onCallTap != null) ...[
                  InkWell(
                    onTap: onCallTap,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: const Icon(
                        Icons.phone_rounded,
                        color: Color(0xFF005D9E),
                        size: 19,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],

                // Quick WhatsApp
                if (onChatTap != null) ...[
                  InkWell(
                    onTap: onChatTap,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                      child: const Icon(
                        Icons.chat_bubble_rounded,
                        color: Color(0xFF16A34A),
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],

                // Primary Button: Lacak Penuh (Peta & Detail)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onTrackFullTap,
                    icon: const Icon(Icons.navigation_rounded, size: 16),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Lacak Penuh (Peta & Detail)',
                        maxLines: 1,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF005D9E),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator(String label, int index, int current) {
    final isDone = current > index;
    final isActive = current == index;

    final color = isDone
        ? const Color(0xFF16A34A)
        : (isActive ? const Color(0xFF005D9E) : const Color(0xFFCBD5E1));

    return Column(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: isDone ? const Color(0xFF16A34A) : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: color,
              width: isActive ? 3 : 2,
            ),
          ),
          child: isDone
              ? const Icon(Icons.check, size: 8, color: Colors.white)
              : null,
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: isActive || isDone ? FontWeight.w700 : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildStepLine(int index, int current) {
    final isDone = current > index;
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 12),
        color: isDone ? const Color(0xFF16A34A) : const Color(0xFFE2E8F0),
      ),
    );
  }
}
