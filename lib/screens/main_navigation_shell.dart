import 'package:flutter/material.dart';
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
      backgroundColor: const Color(0xFFF8FAFC),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          CustomerHomeScreen(
            key: _homeKey,
            onOpenActiveOrderTracking: () => _selectTab(1),
            onOpenProfile: () => _selectTab(2),
          ),
          CustomerActivityScreen(
            key: _activityKey,
            onBackToHome: () => _selectTab(0),
            onOpenProfile: () => _selectTab(2),
          ),
          CustomerProfileScreen(
            key: _profileKey,
            onNavigateToActivity: () => _selectTab(1),
            onProfileUpdated: () {
              _homeKey.currentState?.refreshProfileHeader();
              _activityKey.currentState?.refreshProfileHeader();
            },
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(
            top: BorderSide(color: Color(0xFFE2E8F0), width: 1),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 10,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          child: SizedBox(
            height: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavBarItem(
                  icon: Icons.home_rounded,
                  label: 'Beranda',
                  isSelected: _currentIndex == 0,
                  onTap: () => _selectTab(0),
                ),
                _NavBarItem(
                  icon: Icons.assignment_rounded,
                  label: 'Aktivitas',
                  isSelected: _currentIndex == 1,
                  onTap: () => _selectTab(1),
                ),
                _NavBarItem(
                  icon: Icons.person_rounded,
                  label: 'Profil',
                  isSelected: _currentIndex == 2,
                  onTap: () => _selectTab(2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.primaryBlue : const Color(0xFF64748B);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 23),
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
