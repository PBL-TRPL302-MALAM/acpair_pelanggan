import 'package:flutter/material.dart';
import '../../data/order_manager.dart';
import '../../models/layanan_model.dart';
import '../../models/notification_model.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../activity/customer_activity_screen.dart';
import '../order/order_booking_wizard_screen.dart';
import 'widgets/active_order_banner.dart';
import 'widgets/active_order_bottom_sheet.dart';
import 'widgets/guarantee_standard_section.dart';
import 'widgets/home_hero_banner.dart';
import 'widgets/home_search_bar.dart';
import 'widgets/home_top_bar.dart';
import 'widgets/maintenance_tips_section.dart';
import 'widgets/notifications_sheet.dart';
import 'widgets/service_grid_section.dart';

class CustomerHomeScreen extends StatefulWidget {
  final bool initialShowActiveOrder;
  final VoidCallback? onOpenActiveOrderTracking;
  final VoidCallback? onOpenProfile;
  final ValueChanged<int>? onUnreadNotificationCountChanged;

  const CustomerHomeScreen({
    super.key,
    this.initialShowActiveOrder = false,
    this.onOpenActiveOrderTracking,
    this.onOpenProfile,
    this.onUnreadNotificationCountChanged,
  });

  @override
  State<CustomerHomeScreen> createState() => CustomerHomeScreenState();
}

class CustomerHomeScreenState extends State<CustomerHomeScreen> {
  Future<void> refreshProfileHeader() => _loadCustomerName();
  void openNotificationsSheet() {
    if (_notifications.isEmpty && !_isLoadingNotifications) {
      _fetchNotifications();
    }
    _showNotificationsSheet();
  }
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  double _scrollProgress = 0.0;
  late bool _hasActiveOrder;

  String _customerName = 'Pelanggan ACPair';
  String? _fotoProfil;
  List<LayananModel> _layananList = [];
  bool _isLoadingLayanan = true;
  String? _layananError;
  String _searchQuery = '';
  List<NotificationModel> _notifications = [];
  int _unreadNotificationCount = 0;
  bool _isLoadingNotifications = false;

  @override
  void initState() {
    super.initState();
    _hasActiveOrder =
        widget.initialShowActiveOrder || OrderManager.hasActiveOrder.value;
    OrderManager.hasActiveOrder.addListener(_syncActiveOrder);
    _scrollController.addListener(_onScroll);
    _loadCustomerName();
    _fetchLayanan();
    _fetchNotifications();
  }

  Future<void> _loadCustomerName() async {
    String userId = '';
    try {
      final userData = await ApiService.getUserData();
      userId = (userData['id'] ?? await ApiService.getUserId() ?? '').trim();
      final savedName = userData['nama'];
      final savedFoto = userData['foto_profil'];
      if (mounted) {
        setState(() {
          if (savedName != null && savedName.trim().isNotEmpty) {
            _customerName = savedName.trim();
          }
          _fotoProfil = (savedFoto != null && savedFoto.trim().isNotEmpty)
              ? savedFoto.trim()
              : null;
        });
      }
    } catch (_) {
      // Tetap gunakan nama fallback jika SharedPreferences belum tersedia
    }

    if (userId.isNotEmpty) {
      try {
        final res = await ApiService.getPelangganProfil(userId);
        if (!mounted) return;
        if (res['success'] == true && res['data'] is Map) {
          final data = res['data'] as Map<String, dynamic>;
          final nama = (data['nama'] ?? '').toString().trim();
          final foto = (data['foto_profil'] ?? '').toString().trim();
          setState(() {
            if (nama.isNotEmpty) _customerName = nama;
            _fotoProfil = foto.isNotEmpty ? foto : _fotoProfil;
          });
        }
      } catch (_) {}
    }
  }

  Future<void> _fetchLayanan() async {
    if (mounted) {
      setState(() {
        _isLoadingLayanan = true;
        _layananError = null;
      });
    }

    try {
      final items = await ApiService.getLayanan();
      if (!mounted) return;
      setState(() {
        _layananList = items;
        _isLoadingLayanan = false;
        _layananError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingLayanan = false;
        _layananError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _handleRefresh() async {
    await Future.wait([
      _loadCustomerName(),
      _fetchLayanan(),
      _fetchNotifications(),
    ]);
  }

  Future<void> _fetchNotifications() async {
    if (mounted) {
      setState(() => _isLoadingNotifications = true);
    }
    try {
      final items = await ApiService.getNotifications();
      final unreadCount =
          await ApiService.getUnreadNotificationCount(items);
      if (!mounted) return;
      setState(() {
        _notifications = items;
        _unreadNotificationCount = unreadCount;
        _isLoadingNotifications = false;
      });
      widget.onUnreadNotificationCountChanged?.call(unreadCount);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingNotifications = false);
    }
  }

  Future<void> _markAllNotificationsAsRead() async {
    final ids = _notifications.map((n) => n.id).toList();
    if (ids.isNotEmpty) {
      await ApiService.markNotificationsAsRead(ids);
    }
    if (mounted) {
      setState(() {
        _unreadNotificationCount = 0;
      });
      widget.onUnreadNotificationCountChanged?.call(0);
    }
  }

  void _showNotificationsSheet() {
    _markAllNotificationsAsRead();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => NotificationsSheet(
        notifications: _notifications,
        isLoading: _isLoadingNotifications,
        onRefresh: () async {
          await _fetchNotifications();
          await _markAllNotificationsAsRead();
        },
        onMarkAllAsRead: _markAllNotificationsAsRead,
        onNotificationTap: (notif) {
          Navigator.of(ctx).pop();
          if (notif.orderId != null && notif.orderId! > 0) {
            _navigateToTracking();
          }
        },
      ),
    );
  }

  List<LayananModel> get _filteredLayanan {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _layananList;
    return _layananList.where((item) {
      return item.nama.toLowerCase().contains(query) ||
          item.deskripsi.toLowerCase().contains(query) ||
          (item.kategori?.toLowerCase().contains(query) ?? false);
    }).toList();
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

  void _navigateToBooking({
    int? layananId,
    String? categoryTitle,
    LayananModel? service,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderBookingWizardScreen(
          initialServiceId: layananId ?? service?.id,
          initialLayananId: layananId ?? service?.id,
          initialCategoryTitle: categoryTitle ?? service?.nama,
          selectedService: service,
          initialService: service,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.pageBackgroundGradientStart,
              AppColors.pageBackgroundGradientMid,
              AppColors.pageBackgroundGradientEnd,
            ],
            stops: [0.0, 0.45, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Stack(
              children: [
                // 1. Scrollable Content (starts right beneath the fixed top bar)
                RefreshIndicator(
                  onRefresh: _handleRefresh,
                  color: AppColors.primaryBlue,
                  edgeOffset: 64,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: EdgeInsets.fromLTRB(
                      18,
                      68,
                      18,
                      _hasActiveOrder ? 200 : 28,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Greeting Nama Pelanggan yang Sedang Login
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Selamat datang kembali,',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSubtitle,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Halo, $_customerName',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textHeadline,
                                        letterSpacing: -0.3,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Search & Katalog Bar
                        HomeSearchBar(
                          controller: _searchController,
                          onChanged: (value) {
                            setState(() => _searchQuery = value);
                          },
                          onKatalogTap: () => _navigateToBooking(),
                        ),
                        const SizedBox(height: 16),

                        // 3. Ongoing Order Banner (Jika ada pesanan berjalan)
                        if (_hasActiveOrder &&
                            OrderManager.activeOrder.value != null) ...[
                          ActiveOrderBanner(
                            order: OrderManager.activeOrder.value!,
                            onLihatPetaTap: _navigateToTracking,
                          ),
                          const SizedBox(height: 16),
                        ],

                        // 4. Hero Banner (Service AC Terpercaya)
                        HomeHeroBanner(
                          onPesanSekarangTap: () => _navigateToBooking(),
                        ),
                        const SizedBox(height: 22),

                        // 5. Katalog Layanan Dinamis dari GET /layanan (Maksimal 4 Layanan di Beranda)
                        ServiceGridSection(
                          layananList: _filteredLayanan.take(4).toList(),
                          isLoading: _isLoadingLayanan,
                          errorMessage: _layananError,
                          onRetry: _fetchLayanan,
                          onLayananTap: (layanan) => _navigateToBooking(
                            layananId: layanan.id,
                            categoryTitle: layanan.nama,
                            service: layanan,
                          ),
                          onPilihJadwalkanTap: () => _navigateToBooking(),
                        ),
                        const SizedBox(height: 22),

                        // 6. ACPair Guarantee Standard
                        GuaranteeStandardSection(
                          onStandardInfoTap: () {
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                title: const Text(
                                  'ACPair Guarantee Standard',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                content: const Text(
                                  'Setiap layanan AC dilengkapi garansi pengerjaan 30 hari, teknisi bersertifikasi BNSP, dan tarif transparan sesuai katalog.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF475569),
                                    height: 1.45,
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text('Mengerti'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 22),

                        // 7. Tips Perawatan AC
                        MaintenanceTipsSection(
                          onTipTap: (tip) {
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                title: Text(
                                  tip.title,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                content: Text(
                                  'Kategori: ${tip.tag} (${tip.readTime}).\n\nLakukan pembersihan filter dan pengecekan rutin setiap 3 bulan agar performa pendinginan tetap optimal dan konsumsi listrik lebih hemat.',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF475569),
                                    height: 1.45,
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text('Tutup'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // 2. Fixed Top Bar (pinned to the top, reacts to scroll movement)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: ValueListenableBuilder<int>(
                    valueListenable: ApiService.unreadNotificationCount,
                    builder: (context, unreadCount, _) => HomeTopBar(
                      scrollProgress: _scrollProgress,
                      customerName: _customerName,
                      fotoProfil: _fotoProfil,
                      notificationCount: unreadCount > 0
                          ? unreadCount
                          : _unreadNotificationCount,
                      onNotificationTap: _showNotificationsSheet,
                      onProfileTap: () {
                        widget.onOpenProfile?.call();
                      },
                    ),
                  ),
                ),

                // Floating Live Tracking Card (Tampil di bagian bawah jika pesanan aktif)
                if (_hasActiveOrder && OrderManager.activeOrder.value != null)
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 12,
                    child: ActiveOrderBottomSheet(
                      order: OrderManager.activeOrder.value!,
                      onChatTap: _navigateToTracking,
                      onCallTap: _navigateToTracking,
                      onDetailTap: _navigateToTracking,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}
