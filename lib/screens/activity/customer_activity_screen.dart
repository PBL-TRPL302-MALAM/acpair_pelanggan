import 'package:flutter/material.dart';
import '../../data/mock_activity_data.dart';
import '../../data/mock_home_data.dart';
import '../../data/order_manager.dart';
import '../../models/activity_history_model.dart';
import '../../models/activity_order_model.dart';
import '../order/order_booking_wizard_screen.dart';
import 'views/activity_all_tab_view.dart';
import 'views/activity_history_tab_view.dart';
import 'views/activity_in_process_tab_view.dart';
import 'views/activity_live_tracking_sheet.dart';
import 'widgets/activity_segmented_tab_bar.dart';
import '../home/widgets/home_top_bar.dart';

class CustomerActivityScreen extends StatefulWidget {
  final int initialTabIndex;
  final ActivityOrderState initialStage;
  final VoidCallback? onBackToHome;
  final VoidCallback? onOpenProfile;

  const CustomerActivityScreen({
    super.key,
    this.initialTabIndex = 0,
    this.initialStage = ActivityOrderState.enRoute,
    this.onBackToHome,
    this.onOpenProfile,
  });

  @override
  State<CustomerActivityScreen> createState() => _CustomerActivityScreenState();
}

class _CustomerActivityScreenState extends State<CustomerActivityScreen> {
  late int _selectedTabIndex; // 0: Dalam Proses, 1: Riwayat, 2: Semua
  late ActivityOrderState _currentStage;
  late String _selectedUnit;
  late String _selectedLocation;
  bool _isSortNewest = true;
  late List<ActivityHistoryItem> _historyItems;

  @override
  void initState() {
    super.initState();
    _selectedTabIndex = widget.initialTabIndex;
    _currentStage = widget.initialStage;
    _selectedUnit = MockActivityRepository.unitFilters[1]; // 'AC Kamar Utama (Daikin 1 PK)' sesuai Foto 1
    _selectedLocation = MockActivityRepository.locationOptions[0];
    _historyItems = List.from(MockActivityRepository.initialHistoryItems);
  }

  void _handleOpenLiveTracking() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => ActivityLiveTrackingSheet(
          initialStage: _currentStage,
          onOrderFinished: () {
            setState(() {
              // Menambahkan riwayat baru saat order selesai
              _historyItems.insert(
                0,
                ActivityHistoryItem(
                  id: 'HIST-${DateTime.now().millisecondsSinceEpoch}',
                  orderCode: 'ACP-88421',
                  serviceTitle: '2× Cuci AC Daikin Inverter 1 PK',
                  dateText: 'Hari ini • Baru saja',
                  dateTime: DateTime.now(),
                  technicianName: 'Mas Adi Nugroho',
                  price: 135000,
                  formattedPrice: 'Rp 135.000',
                  unitName: _selectedUnit,
                ),
              );
            });
          },
        ),
      ),
    );
  }

  void _handleReorder(ActivityHistoryItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => OrderBookingWizardScreen(
          initialStep: 1,
          initialCategoryTitle: item.serviceTitle,
        ),
      ),
    );
  }

  void _handleBookNewService() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => const OrderBookingWizardScreen(initialStep: 1),
      ),
    );
  }

  void _showLocationPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pilih Lokasi Layanan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...MockActivityRepository.locationOptions.map((loc) {
              final isSelected = _selectedLocation == loc;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.location_on_rounded,
                  color: isSelected ? const Color(0xFF0077C8) : const Color(0xFF64748B),
                ),
                title: Text(
                  loc,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                    color: isSelected ? const Color(0xFF0077C8) : const Color(0xFF1E293B),
                  ),
                ),
                trailing: isSelected
                    ? const Icon(Icons.check_circle_rounded, color: Color(0xFF0077C8))
                    : null,
                onTap: () {
                  setState(() => _selectedLocation = loc);
                  Navigator.pop(ctx);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showUnitPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pilih Unit Pendingin',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...MockActivityRepository.unitFilters.map((unit) {
              final isSelected = _selectedUnit == unit;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.ac_unit_rounded,
                  color: isSelected ? const Color(0xFF0077C8) : const Color(0xFF64748B),
                ),
                title: Text(
                  unit,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                    color: isSelected ? const Color(0xFF0077C8) : const Color(0xFF1E293B),
                  ),
                ),
                trailing: isSelected
                    ? const Icon(Icons.check_circle_rounded, color: Color(0xFF0077C8))
                    : null,
                onTap: () {
                  setState(() => _selectedUnit = unit);
                  Navigator.pop(ctx);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showExportReportFeedback() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Mengunduh rekap riwayat servis ACPair (PDF/Excel)...'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showNotificationFeedback() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Notifikasi: Teknisi Mas Adi sedang menuju lokasi Anda.'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showDevSimulateMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Simulasi Pesanan (Pengujian Pengembang)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.add_shopping_cart_rounded, color: Color(0xFF16A34A)),
                title: const Text('Buat Pesanan Aktif Berjalan'),
                onTap: () {
                  Navigator.pop(ctx);
                  OrderManager.startSearchingOrder();
                  setState(() => _selectedTabIndex = 0);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: Color(0xFFDC2626)),
                title: const Text('Kosongkan Pesanan Aktif (Uji Empty State)'),
                onTap: () {
                  Navigator.pop(ctx);
                  OrderManager.cancelOrder();
                  setState(() => _selectedTabIndex = 0);
                },
              ),
              ListTile(
                leading: const Icon(Icons.change_circle_outlined, color: Color(0xFF0077C8)),
                title: const Text('Ganti Tahap Servis (1. Rute / 2. Tiba / 3. Pengerjaan / 4. Selesai)'),
                onTap: () {
                  Navigator.pop(ctx);
                  _cycleStage();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _cycleStage() {
    setState(() {
      switch (_currentStage) {
        case ActivityOrderState.enRoute:
          _currentStage = ActivityOrderState.arrived;
          break;
        case ActivityOrderState.arrived:
          _currentStage = ActivityOrderState.inProgress;
          break;
        case ActivityOrderState.inProgress:
          _currentStage = ActivityOrderState.completed;
          break;
        case ActivityOrderState.completed:
          _currentStage = ActivityOrderState.enRoute;
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: OrderManager.hasActiveOrder,
      builder: (context, hasActiveOrder, _) {
        return ValueListenableBuilder<ActiveOrderModel?>(
          valueListenable: OrderManager.activeOrder,
          builder: (context, activeOrder, _) {
            final inProcessCount = hasActiveOrder ? 1 : 0;
            final historyCount = _historyItems.length;

            return Scaffold(
              backgroundColor: const Color(0xFFF8FAFC),
              body: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Top App Bar (Brand + Alamat Dropdown + Bell + Avatar)
                        _buildTopAppBar(),

                        // 2. Header Section (PELACAKAN & RIWAYAT + Judul + Icon Download)
                        _buildHeaderSection(),

                        const SizedBox(height: 12),

                        // 3. Segmented Tab Bar (Dalam Proses, Riwayat, Semua)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: ActivitySegmentedTabBar(
                            selectedIndex: _selectedTabIndex,
                            inProcessCount: inProcessCount,
                            historyCount: historyCount,
                            onTabSelected: (idx) {
                              setState(() => _selectedTabIndex = idx);
                            },
                          ),
                        ),

                        const SizedBox(height: 10),

                        // 4. Tab Views Content
                        Expanded(
                          child: IndexedStack(
                            index: _selectedTabIndex,
                            children: [
                              // Tab 0: Dalam Proses (Empty State vs Active Order Card)
                              ActivityInProcessTabView(
                                hasActiveOrder: hasActiveOrder,
                                activeOrder: activeOrder,
                                currentStage: _currentStage,
                                onTrackFullTap: _handleOpenLiveTracking,
                                onBookServiceTap: _handleBookNewService,
                                onChatTap: () => ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Menghubungi Mas Adi via WhatsApp...')),
                                ),
                                onCallTap: () => ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Menghubungi Mas Adi via telepon...')),
                                ),
                                onCancelOrder: () => OrderManager.cancelOrder(),
                              ),

                              // Tab 1: Riwayat Servis (Foto 1)
                              ActivityHistoryTabView(
                                items: _historyItems,
                                unitFilters: MockActivityRepository.unitFilters,
                                selectedUnit: _selectedUnit,
                                isSortNewest: _isSortNewest,
                                onSelectUnit: (u) => setState(() => _selectedUnit = u),
                                onToggleSort: () => setState(() => _isSortNewest = !_isSortNewest),
                                onReorder: _handleReorder,
                                onCardTap: (item) => _handleReorder(item),
                              ),

                              // Tab 2: Semua (Kombinasi Pesanan Berjalan + Riwayat)
                              ActivityAllTabView(
                                hasActiveOrder: hasActiveOrder,
                                activeOrder: activeOrder,
                                currentStage: _currentStage,
                                historyItems: _historyItems,
                                unitFilters: MockActivityRepository.unitFilters,
                                selectedUnit: _selectedUnit,
                                isSortNewest: _isSortNewest,
                                onSelectUnit: (u) => setState(() => _selectedUnit = u),
                                onToggleSort: () => setState(() => _isSortNewest = !_isSortNewest),
                                onTrackFullTap: _handleOpenLiveTracking,
                                onReorder: _handleReorder,
                                onChatTap: () => ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Menghubungi Mas Adi via WhatsApp...')),
                                ),
                                onCallTap: () => ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Menghubungi Mas Adi via telepon...')),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTopAppBar() {
    return HomeTopBar(
      backgroundColor: Colors.white,
      onNotificationTap: _showNotificationFeedback,
      onProfileTap: () {
        if (widget.onOpenProfile != null) {
          widget.onOpenProfile!();
        } else {
          _showDevSimulateMenu();
        }
      },
    );
  }

  Widget _buildHeaderSection() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Title & Download/Export Icon
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'PELACAKAN & RIWAYAT',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF64748B),
                      letterSpacing: 0.8,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Aktivitas Saya',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                      letterSpacing: -0.4,
                    ),
                  ),
                ],
              ),

              // Export/Download Report Button (Foto 1 & 2)
              InkWell(
                onTap: _showExportReportFeedback,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFDBEAFE)),
                  ),
                  child: const Icon(
                    Icons.file_download_outlined,
                    color: Color(0xFF0077C8),
                    size: 20,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Dropdown Filter Pills (Lokasi ⌵ & Unit Pendingin ⌵)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              // Location Pill
              InkWell(
                onTap: _showLocationPicker,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 14,
                        color: Color(0xFF0077C8),
                      ),
                      const SizedBox(width: 4),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 140),
                        child: Text(
                          _selectedLocation,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF334155),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: Color(0xFF64748B),
                      ),
                    ],
                  ),
                ),
              ),

              // Unit Pill
              InkWell(
                onTap: _showUnitPicker,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFDBEAFE)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cyclone_rounded,
                        size: 14,
                        color: Color(0xFF0077C8),
                      ),
                      const SizedBox(width: 6),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 160),
                        child: Text(
                          _selectedUnit,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF005D9E),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: Color(0xFF0077C8),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
