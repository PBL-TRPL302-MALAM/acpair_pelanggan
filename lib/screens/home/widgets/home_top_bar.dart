import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class HomeTopBar extends StatelessWidget {
  final VoidCallback? onNotificationTap;
  final VoidCallback? onProfileTap;
  final double scrollProgress;
  final String? customerName;
  final String? fotoProfil;
  final String avatarAsset;
  final Color? backgroundColor;
  final int notificationCount;

  const HomeTopBar({
    super.key,
    this.onNotificationTap,
    this.onProfileTap,
    this.scrollProgress = 0.0,
    this.customerName,
    this.fotoProfil,
    this.avatarAsset = 'icon/customer_avatar.jpg',
    this.backgroundColor,
    this.notificationCount = 0,
  });

  String _getInitial(String? name) {
    final clean = (name ?? '').trim();
    if (clean.isEmpty) return '?';
    return clean[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final t = scrollProgress.clamp(0.0, 1.0);

    // Color darkens smoothly as scroll progress increases:
    // From pageBackground (#F8FAFC) to a darker slate surface (#DCE6F2)
    final bgColor = backgroundColor ??
        Color.lerp(
          const Color(0xFFF8FAFC),
          const Color(0xFFDCE6F2),
          t,
        )!;

    final borderColor = const Color(0xFF94A3B8).withValues(alpha: 0.35 * t);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10 * t, sigmaY: 10 * t),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          curve: Curves.easeOut,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: bgColor,
            border: Border(
              bottom: BorderSide(
                color: borderColor,
                width: 1,
              ),
            ),
            boxShadow: t > 0.05
                ? [
                    BoxShadow(
                      color: const Color(0x18000000).withValues(alpha: 0.12 * t),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
        // Brand Logo + Title
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              padding: const EdgeInsets.all(2),
              child: Image.asset(
                'icon/logo-removebg-preview.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.ac_unit, size: 28, color: AppColors.primaryBlue),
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
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0A3B72),
                    letterSpacing: -0.4,
                    height: 1.1,
                  ),
                ),
                Text(
                  'Servis Terpercaya',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ],
        ),

        const Spacer(),

        // Notification Bell Icon with Number Badge
        InkWell(
          onTap: onNotificationTap,
          borderRadius: BorderRadius.circular(50),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: Color(0xFF334155),
                  size: 21,
                ),
                if (notificationCount > 0)
                  Positioned(
                    top: 5,
                    right: 5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x26EF4444),
                            blurRadius: 4,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          notificationCount > 99 ? '99+' : '$notificationCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            height: 1,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 8),

        // Profile Avatar with Green Status Dot (Initials or Network Photo)
        InkWell(
          onTap: onProfileTap,
          borderRadius: BorderRadius.circular(50),
          child: Stack(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF0B63B8),
                  border: Border.all(color: const Color(0xFFBEDBFE), width: 1.5),
                ),
                child: ClipOval(
                  child: (fotoProfil != null && fotoProfil!.trim().isNotEmpty)
                      ? Image.network(
                          fotoProfil!.trim(),
                          key: ValueKey(fotoProfil!.trim()),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Center(
                            child: Text(
                              _getInitial(customerName),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            _getInitial(customerName),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  ),
),
);
  }
}
