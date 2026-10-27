import 'package:flutter/material.dart';

class OrderStepIndicator extends StatelessWidget {
  final int currentStep; // 1, 2, or 3
  final Function(int)? onStepTap;

  const OrderStepIndicator({
    super.key,
    required this.currentStep,
    this.onStepTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      color: Colors.white,
      child: Row(
        children: [
          // Step 1: Unit
          _buildStepItem(
            stepNumber: 1,
            label: '1. Unit',
            isCurrent: currentStep == 1,
            isCompleted: currentStep > 1,
          ),

          // Connecting Line 1-2
          Expanded(
            child: Container(
              height: 2.5,
              margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
              color: currentStep > 1
                  ? const Color(0xFF059669)
                  : const Color(0xFFCBD5E1),
            ),
          ),

          // Step 2: Keluhan
          _buildStepItem(
            stepNumber: 2,
            label: '2. Keluhan',
            isCurrent: currentStep == 2,
            isCompleted: currentStep > 2,
          ),

          // Connecting Line 2-3
          Expanded(
            child: Container(
              height: 2.5,
              margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
              color: currentStep > 2
                  ? const Color(0xFF059669)
                  : const Color(0xFFCBD5E1),
            ),
          ),

          // Step 3: Rincian
          _buildStepItem(
            stepNumber: 3,
            label: '3. Rincian',
            isCurrent: currentStep == 3,
            isCompleted: false,
          ),
        ],
      ),
    );
  }

  Widget _buildStepItem({
    required int stepNumber,
    required String label,
    required bool isCurrent,
    required bool isCompleted,
  }) {
    Color circleBg;
    Widget circleContent;

    if (isCompleted) {
      circleBg = const Color(0xFF059669); // Green check
      circleContent = const Icon(
        Icons.check_rounded,
        size: 16,
        color: Colors.white,
      );
    } else if (isCurrent) {
      circleBg = const Color(0xFF006699); // Active blue
      circleContent = Text(
        '$stepNumber',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      );
    } else {
      circleBg = const Color(0xFF0284C7); // Upcoming blue
      circleContent = Text(
        '$stepNumber',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      );
    }

    return InkWell(
      onTap: onStepTap != null && (isCompleted || isCurrent)
          ? () => onStepTap!(stepNumber)
          : null,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: circleBg,
              shape: BoxShape.circle,
              boxShadow: isCurrent
                  ? const [
                      BoxShadow(
                        color: Color(0x33006699),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Center(child: circleContent),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
              color: isCurrent
                  ? const Color(0xFF0A3B72)
                  : (isCompleted
                      ? const Color(0xFF059669)
                      : const Color(0xFF64748B)),
            ),
          ),
        ],
      ),
    );
  }
}
