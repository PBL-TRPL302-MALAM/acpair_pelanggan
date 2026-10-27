import 'package:flutter/material.dart';
import '../../data/mock_home_data.dart';
import '../../data/order_manager.dart';
import '../order/order_booking_wizard_screen.dart';
import '../activity/customer_activity_screen.dart';
import 'widgets/active_order_banner.dart';
import 'widgets/active_order_bottom_sheet.dart';
import 'widgets/guarantee_standard_section.dart';
import 'widgets/home_hero_banner.dart';
import 'widgets/home_search_bar.dart';
import 'widgets/home_top_bar.dart';
import 'widgets/maintenance_tips_section.dart';
import 'widgets/service_grid_section.dart';

class CustomerHomeScreen extends StatefulWidget {
  final bool initialShowActiveOrder;
  final VoidCallback? onOpenActiveOrderTracking;
  final VoidCallback? onOpenProfile;

  const CustomerHomeScreen({
    super.key,
    this.initialShowActiveOrder = false,
    this.onOpenActiveOrderTracking,
    this.onOpenProfile,
  });

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  double _scrollProgress = 0.0;
  late bool _hasActiveOrder;

  @override
  void initState() {
    super.initState();
    _hasActiveOrder =
        widget.initialShowActiveOrder || OrderManager.hasActiveOrder.value;
    OrderManager.hasActiveOrder.addListener(_syncActiveOrder);
    _scrollController.addListener(_onScroll);
  }

  void _syncActiveOrder() {
    if (mounted) {
      setState(() {
        _hasActiveOrder = OrderManager.hasActiveOrder.value;
      });
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    // Normalized scroll progress from 0.0 to 1.0 across 60px of scroll
    final progress = (_scrollController.offset / 60.0).clamp(0.0, 1.0);
    if ((progress - _scrollProgress).abs() > 0.01) {
      setState(() => _scrollProgress = progress);
    }
  }

  @override
  void dispose() {
    OrderManager.hasActiveOrder.removeListener(_syncActiveOrder);
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }



  void _navigateToBooking({String? categoryTitle}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderBookingWizardScreen(
          initialCategoryTitle: categoryTitle,
        ),
      ),
    );
  }

  void _navigateToTracking() {
    if (widget.onOpenActiveOrderTracking != null) {
      widget.onOpenActiveOrderTracking!();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CustomerActivityScreen(),
      ),
    );
  }

  void _showFeedback(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Stack(
              children: [
                // 1. Scrollable Content (starts right beneath the fixed top bar)
                SingleChildScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    18,
                    68,
                    18,
                    _hasActiveOrder ? 200 : 28,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Search & Katalog Bar
                      HomeSearchBar(
                        controller: _searchController,
                        onKatalogTap: () => _navigateToBooking(),
                      ),
                      const SizedBox(height: 16),

                      // 3. Ongoing Order Banner (Jika ada pesanan berjalan)
                      if (_hasActiveOrder) ...[
                        ActiveOrderBanner(
                          order: OrderManager.activeOrder.value ??
                              MockHomeRepository.sampleActiveOrder,
                          onLihatPetaTap: _navigateToTracking,
                        ),
                        const SizedBox(height: 16),
                      ],

                      // 4. Hero Banner (Service AC Terpercaya)
                      HomeHeroBanner(
                        onPesanSekarangTap: () => _navigateToBooking(),
                      ),
                      const SizedBox(height: 22),

                      // 5. Kategori Layanan Grid (4 Pilihan)
                      ServiceGridSection(
                        onCategoryTap: (cat) =>
                            _navigateToBooking(categoryTitle: cat.title),
                        onPilihJadwalkanTap: () => _navigateToBooking(),
                      ),
                      const SizedBox(height: 22),

                      // 6. ACPair Guarantee Standard
                      GuaranteeStandardSection(
                        onStandardInfoTap: () => _showFeedback(
                          'ACPair Guarantee: Standar SOP bergaransi 30 hari & teknisi BNSP.',
                        ),
                      ),
                      const SizedBox(height: 22),

                      // 7. Tips Perawatan AC
                      MaintenanceTipsSection(
                        onTipTap: (tip) => _showFeedback(
                          'Membuka artikel: ${tip.title}',
                        ),
                        onBacaEdukasiTap: () => _showFeedback(
                          'Membuka pusat artikel edukasi perawatan AC.',
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. Fixed Top Bar (pinned to the top, reacts to scroll movement)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: HomeTopBar(
                    scrollProgress: _scrollProgress,
                    onNotificationTap: () =>
                        _showFeedback('Tidak ada notifikasi baru.'),
                    onProfileTap: () {
                      if (widget.onOpenProfile != null) {
                        widget.onOpenProfile!();
                      } else {
                        _showFeedback('Membuka profil akun pelanggan.');
                      }
                    },
                  ),
                ),

                // Floating Live Tracking Card (Tampil di bagian bawah jika pesanan aktif)
                if (_hasActiveOrder)
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 12,
                    child: ActiveOrderBottomSheet(
                      order: OrderManager.activeOrder.value ??
                          MockHomeRepository.sampleActiveOrder,
                      onChatTap: () => _showFeedback(
                        'Menghubungi Teknisi via WhatsApp ACPair...',
                      ),
                      onCallTap: () => _showFeedback(
                        'Memanggil nomor telepon teknisi...',
                      ),
                      onDetailTap: _navigateToTracking,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
