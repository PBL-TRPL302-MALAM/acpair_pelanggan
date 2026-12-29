import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import 'activity/customer_activity_screen.dart';
import 'home/customer_home_screen.dart';
import 'profile/customer_profile_screen.dart';

class MainNavigationShell extends StatefulWidget {
  final int initialIndex;

  const MainNavigationShell({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  late int _currentIndex;
  int _unreadNotificationCount = 0;
  final GlobalKey<CustomerHomeScreenState> _homeKey =
      GlobalKey<CustomerHomeScreenState>();
  final GlobalKey<CustomerActivityScreenState> _activityKey =
      GlobalKey<CustomerActivityScreenState>();
  final GlobalKey<CustomerProfileScreenState> _profileKey =
      GlobalKey<CustomerProfileScreenState>();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
    if (index == 0) {
      _homeKey.currentState?.refreshProfileHeader();
    } else if (index == 1) {
      _activityKey.currentState?.refreshOrders();
    } else if (index == 2) {
      _profileKey.currentState?.refreshProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          CustomerHomeScreen(
            key: _homeKey,
            onOpenActiveOrderTracking: () => _selectTab(1),
            onOpenProfile: () => _selectTab(2),
            onUnreadNotificationCountChanged: (count) {
              if (mounted && _unreadNotificationCount != count) {
                setState(() => _unreadNotificationCount = count);
              }
            },
          ),
          CustomerActivityScreen(
            key: _activityKey,
            onBackToHome: () => _selectTab(0),
            onOpenProfile: () => _selectTab(2),
            onOpenNotifications: () =>
                _homeKey.currentState?.openNotificationsSheet(),
            notificationCount: _unreadNotificationCount,
          ),
          CustomerProfileScreen(
            key: _profileKey,
            onNavigateToActivity: () => _selectTab(1),
            onProfileUpdated: () {
              _homeKey.currentState?.refreshProfileHeader();
              _activityKey.currentState?.refreshProfileHeader();
            },
            onOpenNotifications: () =>
                _homeKey.currentState?.openNotificationsSheet(),
            notificationCount: _unreadNotificationCount,
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(
            top: BorderSide(color: Color(0xFFE2E8F0), width: 1),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _NavBarItem(
                      icon: Icons.home_rounded,
                      label: 'Beranda',
                      isSelected: _currentIndex == 0,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _selectTab(0);
                      },
                    ),
                    _NavBarItem(
                      icon: Icons.assignment_outlined,
                      activeIcon: Icons.assignment_rounded,
                      label: 'Aktivitas',
                      isSelected: _currentIndex == 1,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _selectTab(1);
                      },
                    ),
                    _NavBarItem(
                      icon: Icons.person_outline_rounded,
                      activeIcon: Icons.person_rounded,
                      label: 'Profil',
                      isSelected: _currentIndex == 2,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _selectTab(2);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final IconData? activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        isSelected ? const Color(0xFF0066B2) : const Color(0xFF64748B);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE3F0FF) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? (activeIcon ?? icon) : icon,
              color: color,
              size: 22,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
