import 'package:flutter/material.dart';

class ActivityTopBar extends StatelessWidget {
  final double scrollProgress;
  final VoidCallback? onProfileTap;

  const ActivityTopBar({
    super.key,
    this.scrollProgress = 0.0,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    // Top bar follows fixed standard with dynamic darkening on scroll
    final bgColor = Color.lerp(
      Colors.white.withValues(alpha: 0.95),
      const Color(0xFFF1F5F9).withValues(alpha: 0.98),
      scrollProgress,
    )!;

    final borderColor = Color.lerp(
      const Color(0xFFE2E8F0),
      const Color(0xFFCBD5E1),
      scrollProgress,
    )!;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(bottom: BorderSide(color: borderColor, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04 * scrollProgress),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left: Brand Logo & Title "ACPair Lacak"
          Row(
            children: [
              Image.asset(
                'icon/logo-removebg-preview.png',
                height: 28,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.ac_unit_rounded,
                  color: Color(0xFF006699),
                  size: 26,
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text(
                    'ACPair',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF006699),
                      height: 1.1,
                    ),
                  ),
                  Text(
                    'Lacak',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Right: Status Aktif Chip + User Profile
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4.5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.circle,
                      size: 7,
                      color: Color(0xFF16A34A),
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Status Aktif',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: onProfileTap,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF006699),
                      width: 1.5,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'icon/customer_avatar.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.person,
                        color: Color(0xFF006699),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
