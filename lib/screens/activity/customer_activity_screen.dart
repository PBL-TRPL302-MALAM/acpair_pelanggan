import 'package:flutter/material.dart';
import '../../models/customer_order_model.dart';
import '../../models/temuan_tambahan_model.dart';
import '../../services/api_service.dart';
import '../../services/qris_image_saver.dart';
import '../../theme/app_colors.dart';
import '../../widgets/dynamic_qris_image.dart';
import '../home/widgets/home_top_bar.dart';
import '../home/widgets/notifications_sheet.dart';
import '../order/order_booking_wizard_screen.dart';
import 'widgets/activity_segmented_tab_bar.dart';
import 'widgets/order_tracking_map_card.dart';

class CustomerActivityScreen extends StatefulWidget {
  final int initialTabIndex;
  final VoidCallback? onBackToHome;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenNotifications;
  final int notificationCount;

  const CustomerActivityScreen({
    super.key,
    this.initialTabIndex = 0,
    this.onBackToHome,
    this.onOpenProfile,
    this.onOpenNotifications,
    this.notificationCount = 0,
  });

  @override
  State<CustomerActivityScreen> createState() => CustomerActivityScreenState();
}

class CustomerActivityScreenState extends State<CustomerActivityScreen> {
  late int _selectedTabIndex; // 0: Dalam Proses, 1: Riwayat, 2: Semua
  List<CustomerOrderModel> _orders = [];
  final Map<int, List<TemuanTambahanModel>> _temuanByOrder = {};
  final Set<int> _processingTemuanIds = {};
  final Set<int> _savingQrisOrderIds = {};
  final Set<int> _ratedOrderIdsCache = {};
  final Map<int, int> _ratedScoresCache = {};
  final Map<int, String> _ratedUlasanCache = {};

  bool _isLoading = true;
  bool _isLoadingQris = true;
  String? _qrisUrl;
  String? _errorMessage;
  String? _customerName;
  String? _fotoProfil;

  @override
  void initState() {
    super.initState();
    _selectedTabIndex = widget.initialTabIndex;
    _loadCustomerProfile();
    _fetchOrders();
    _fetchQrisSetting();
  }

  Future<void> _loadCustomerProfile() async {
    try {
      final user = await ApiService.getUserData();
      if (mounted) {
        setState(() {
          _customerName = user['nama'];
          _fotoProfil = user['foto_profil'];
        });
      }
    } catch (_) {}
  }

  Future<void> refreshProfileHeader() => _loadCustomerProfile();

  Future<void> refreshOrders() {
    _loadCustomerProfile();
    _fetchQrisSetting();
    return _fetchOrders();
  }

  Future<void> _fetchQrisSetting({VoidCallback? onSheetUpdated}) async {
    if (mounted) {
      setState(() => _isLoadingQris = true);
      onSheetUpdated?.call();
    }
    final result = await ApiService.getQrisSetting();
    if (!mounted) return;
    setState(() {
      _qrisUrl = result.qrisUrl;
      _isLoadingQris = false;
    });
    onSheetUpdated?.call();
  }

  CustomerOrderModel _applyLocalProgressCache(CustomerOrderModel order) {
    var updated = order;
    if (_ratedOrderIdsCache.contains(order.id)) {
      updated = updated.copyWith(
        isRated: true,
        ratingSkor: _ratedScoresCache[order.id] ?? order.ratingSkor,
        ratingUlasan: _ratedUlasanCache[order.id] ?? order.ratingUlasan,
      );
    }
    return updated;
  }

  Future<void> _fetchOrders() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final userId = (await ApiService.getUserId() ?? '').trim();
      if (userId.isEmpty) {
        if (!mounted) return;
        setState(() {
          _orders = [];
          _isLoading = false;
          _errorMessage = null;
        });
        return;
      }

      final fetched = await ApiService.getPelangganOrders(userId);
      if (!mounted) return;

      final merged = fetched.map(_applyLocalProgressCache).toList();
      setState(() {
        _orders = merged;
        _isLoading = false;
        _errorMessage = null;
      });

      // Muat daftar temuan tambahan untuk setiap pesanan
      for (final order in merged) {
        _fetchTemuanForOrder(order.id);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _fetchTemuanForOrder(int orderId) async {
    try {
      final items = await ApiService.getOrderTemuan(orderId);
      if (!mounted) return;
      setState(() {
        _temuanByOrder[orderId] = items;
      });
    } catch (_) {
      // Abaikan jika pesanan belum memiliki temuan
    }
  }

  void _updateOrderInState(
    int orderId,
    CustomerOrderModel Function(CustomerOrderModel current) updater,
  ) {
    if (!mounted) return;
    setState(() {
      _orders = _orders
          .map((o) => o.id == orderId ? updater(o) : o)
          .toList();
    });
  }

  Future<void> _handleRespondTemuan({
    required CustomerOrderModel order,
    required TemuanTambahanModel temuan,
    required String statusApproval,
    VoidCallback? onSheetUpdated,
  }) async {
    if (_processingTemuanIds.contains(temuan.id)) return;

    setState(() => _processingTemuanIds.add(temuan.id));
    onSheetUpdated?.call();

    final result = await ApiService.respondTemuan(
      temuanId: temuan.id,
      statusApproval: statusApproval,
    );

    if (!mounted) return;
    setState(() => _processingTemuanIds.remove(temuan.id));

    if (result['success'] == true) {
      final updatedTemuan = result['data'] as TemuanTambahanModel?;
      final newBiayaUtama = result['biaya_utama'] as double?;
      final newBiayaTambahan = result['biaya_tambahan_total'] as double?;
      final newBiayaFinal = result['biaya_final'] as double?;

      setState(() {
        final existingList = List<TemuanTambahanModel>.from(
          _temuanByOrder[order.id] ?? const [],
        );
        final idx = existingList.indexWhere((t) => t.id == temuan.id);
        if (idx != -1) {
          existingList[idx] =
              updatedTemuan ??
              existingList[idx].copyWith(statusApproval: statusApproval);
          _temuanByOrder[order.id] = existingList;
        }
      });

      final fallbackTambahan = (_temuanByOrder[order.id] ?? const [])
          .where((t) => t.isDisetujui)
          .fold<double>(0.0, (sum, item) => sum + item.estimasiBiaya);

      _updateOrderInState(order.id, (current) {
        final utama = newBiayaUtama ?? current.biayaUtama;
        final tambahan = newBiayaTambahan ?? fallbackTambahan;
        final finalTotal = newBiayaFinal ?? (utama + tambahan);
        return current.copyWith(
          biayaUtama: utama,
          biayaTambahanTotal: tambahan,
          biayaFinal: finalTotal,
        );
      });

      onSheetUpdated?.call();

      final label = statusApproval == 'disetujui' ? 'disetujui' : 'ditolak';
      _showSnack(
        'Temuan tambahan berhasil $label. Rincian biaya telah diperbarui.',
        backgroundColor: AppColors.success,
      );
    } else {
      onSheetUpdated?.call();
      _showSnack(
        (result['message'] ?? 'Gagal memproses respon temuan.').toString(),
        backgroundColor: AppColors.error,
      );
    }
  }

  Future<void> _handleRefreshPaymentStatus({
    VoidCallback? onSheetUpdated,
  }) async {
    await _fetchOrders();
    if (!mounted) return;
    onSheetUpdated?.call();
  }

  Future<void> _handleSaveQris({
    required CustomerOrderModel order,
    VoidCallback? onSheetUpdated,
  }) async {
    if (_savingQrisOrderIds.contains(order.id)) return;

    setState(() => _savingQrisOrderIds.add(order.id));
    onSheetUpdated?.call();

    final result = await QrisImageSaver.captureAndSaveOrderQris(
      context,
      order,
      qrisUrl: _qrisUrl,
    );

    if (!mounted) return;
    setState(() => _savingQrisOrderIds.remove(order.id));
    onSheetUpdated?.call();

    _showSnack(
      result.message,
      backgroundColor: result.success ? AppColors.success : AppColors.error,
    );
  }

  Future<bool> _handleSubmitRating({
    required CustomerOrderModel order,
    required int skor,
    required String ulasan,
    VoidCallback? onSheetUpdated,
  }) async {
    final result = await ApiService.submitOrderRating(
      orderId: order.id,
      pelangganId: order.pelangganId,
      teknisiId: order.teknisiId ?? 1,
      skor: skor,
      ulasan: ulasan,
    );

    if (!mounted) return false;

    final alreadyRatedError = result['statusCode'] == 422 &&
        (result['message'] ?? '').toString().toLowerCase().contains('sudah');

    if (result['success'] == true || alreadyRatedError) {
      _ratedOrderIdsCache.add(order.id);
      _ratedScoresCache[order.id] = skor;
      _ratedUlasanCache[order.id] = ulasan.trim();

      _updateOrderInState(order.id, (current) {
        return current.copyWith(
          isRated: true,
          ratingSkor: skor,
          ratingUlasan: ulasan.trim(),
        );
      });

      onSheetUpdated?.call();

      _showSnack(
        'Terima kasih atas rating dan ulasan Anda!',
        backgroundColor: AppColors.success,
      );

      // Selalu muat ulang data dari API setelah kirim rating berhasil
      _fetchOrders();
      return true;
    } else {
      onSheetUpdated?.call();
      _showSnack(
        (result['message'] ?? 'Gagal mengirim rating dan ulasan.').toString(),
        backgroundColor: AppColors.error,
      );
      return false;
    }
  }

  void _showSnack(String message, {required Color backgroundColor}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  List<CustomerOrderModel> get _inProcessOrders =>
      _orders.where((o) => o.isActive).toList();

  List<CustomerOrderModel> get _historyOrders =>
      _orders.where((o) => o.isHistory).toList();

  List<CustomerOrderModel> get _visibleOrders {
    switch (_selectedTabIndex) {
      case 0:
        return _inProcessOrders;
      case 1:
        return _historyOrders;
      case 2:
      default:
        return _orders;
    }
  }

  CustomerOrderModel _findLatestOrder(CustomerOrderModel initial) {
    for (final o in _orders) {
      if (o.id == initial.id) return o;
    }
    return initial;
  }

  void _handleBookNewService({int? layananId, String? categoryTitle}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => OrderBookingWizardScreen(
          initialStep: 1,
          initialLayananId: layananId,
          initialCategoryTitle: categoryTitle,
        ),
      ),
    );
  }

  Future<void> _openFallbackNotificationsSheet() async {
    try {
      final items = await ApiService.getNotifications();
      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => NotificationsSheet(
          notifications: items,
          onRefresh: () async {
            await ApiService.getNotifications();
          },
          onNotificationTap: (_) => Navigator.of(ctx).pop(),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memuat notifikasi.'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _openOrderDetailSheet(CustomerOrderModel initialOrder) {
    _fetchTemuanForOrder(initialOrder.id);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final order = _findLatestOrder(initialOrder);
          final temuanList = _temuanByOrder[order.id] ?? const [];

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.88,
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Detail Pesanan ${order.orderCode}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Status: ${order.status}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: order.statusBadgeBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            order.statusDisplayLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: order.statusBadgeText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),
                    const SizedBox(height: 14),

                    // 1. Peta Pelacakan Real-Time Teknisi (Saat status == 'diterima' atau 'menuju_lokasi')
                    if (order.normalizedStatus == 'diterima' ||
                        order.normalizedStatus == 'menuju_lokasi') ...[
                      OrderTrackingMapCard(
                        key: ValueKey('tracking_map_${order.id}'),
                        order: order,
                        onStatusChanged: (_) => _fetchOrders(),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // 2. Kartu Peringatan Temuan Tambahan (Jika ada)
                    if (temuanList.isNotEmpty) ...[
                      _buildTemuanSection(
                        order: order,
                        temuanList: temuanList,
                        onSheetUpdated: () {
                          if (sheetCtx.mounted) setSheetState(() {});
                        },
                      ),
                      const SizedBox(height: 14),
                    ],

                    _buildDetailRow(
                      Icons.build_circle_outlined,
                      'Layanan',
                      order.namaLayanan,
                    ),
                    _buildDetailRow(
                      Icons.engineering_outlined,
                      'Teknisi',
                      order.waitingBroadcastDetailText,
                    ),
                    _buildDetailRow(
                      Icons.calendar_today_rounded,
                      'Jadwal',
                      order.formattedJadwal,
                    ),
                    _buildDetailRow(
                      Icons.location_on_outlined,
                      'Alamat Pengerjaan',
                      order.alamatDetail,
                    ),
                    _buildDetailRow(
                      Icons.my_location_rounded,
                      'Koordinat',
                      (order.lokasiLat.abs() <= 0.0001 &&
                              order.lokasiLng.abs() <= 0.0001)
                          ? 'Belum tersedia'
                          : '${order.lokasiLat.toStringAsFixed(5)}, ${order.lokasiLng.toStringAsFixed(5)}',
                    ),
                    _buildDetailRow(
                      Icons.account_balance_wallet_outlined,
                      'Metode Pembayaran',
                      (order.metodePembayaran ?? '-').toUpperCase(),
                    ),
                    const SizedBox(height: 10),

                    // 2. Rincian Biaya & Tagihan
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFDBEAFE)),
                      ),
                      child: Column(
                        children: [
                          _buildCostRow(
                            'Biaya Utama',
                            order.formattedBiayaUtama,
                          ),
                          const SizedBox(height: 6),
                          _buildCostRow(
                            'Biaya Tambahan',
                            order.formattedBiayaTambahan,
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(height: 1, color: Color(0xFFBFDBFE)),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Total Biaya',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0A3B72),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    order.formattedBiayaFinal,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF006699),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // 3. Pembayaran QRIS & Rating (Ketika status order == 'selesai')
                    if (order.isCompleted) ...[
                      const SizedBox(height: 14),
                      _buildCompletedPaymentAndRatingSection(
                        order: order,
                        onSheetUpdated: () {
                          if (sheetCtx.mounted) setSheetState(() {});
                        },
                      ),
                    ],

                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF334155),
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Tutup',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTemuanSection({
    required CustomerOrderModel order,
    required List<TemuanTambahanModel> temuanList,
    VoidCallback? onSheetUpdated,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: temuanList.map((temuan) {
        final isProcessing = _processingTemuanIds.contains(temuan.id);

        if (temuan.isMenunggu) {
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF59E0B), width: 1.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFD97706),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Temuan Kerusakan Tambahan',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Menunggu Persetujuan',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  temuan.deskripsi,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Estimasi Biaya Tambahan:',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF78350F),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      temuan.formattedEstimasiBiaya,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isProcessing
                            ? null
                            : () => _handleRespondTemuan(
                                  order: order,
                                  temuan: temuan,
                                  statusApproval: 'ditolak',
                                  onSheetUpdated: onSheetUpdated,
                                ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          side: const BorderSide(color: Color(0xFFDC2626)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Tolak',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isProcessing
                            ? null
                            : () => _handleRespondTemuan(
                                  order: order,
                                  temuan: temuan,
                                  statusApproval: 'disetujui',
                                  onSheetUpdated: onSheetUpdated,
                                ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: isProcessing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Text(
                                'Setujui',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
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

        // Sudah disetujui atau ditolak
        final isApproved = temuan.isDisetujui;
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isApproved
                ? const Color(0xFFF0FDF4)
                : const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isApproved
                  ? const Color(0xFFBBF7D0)
                  : const Color(0xFFFECACA),
            ),
          ),
          child: Row(
            children: [
              Icon(
                isApproved
                    ? Icons.check_circle_rounded
                    : Icons.cancel_rounded,
                size: 17,
                color: isApproved
                    ? const Color(0xFF16A34A)
                    : const Color(0xFFDC2626),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      temuan.deskripsi,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      '${temuan.formattedEstimasiBiaya} • ${isApproved ? "Disetujui" : "Ditolak"}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isApproved
                            ? const Color(0xFF15803D)
                            : const Color(0xFFB91C1C),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCompletedPaymentAndRatingSection({
    required CustomerOrderModel order,
    VoidCallback? onSheetUpdated,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // A. Informasi QRIS Statis (Menunggu konfirmasi teknisi) atau Status Lunas
        if (!order.isPaid) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Row(
                        children: [
                          Icon(
                            Icons.qr_code_scanner_rounded,
                            color: Color(0xFF006699),
                            size: 18,
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Scan QRIS AcPair',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      order.formattedBiayaFinal,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF006699),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: 180,
                  height: 180,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: DynamicQrisImage(
                    qrisUrl: _qrisUrl,
                    isLoading: _isLoadingQris,
                    onRetry: () => _fetchQrisSetting(
                      onSheetUpdated: onSheetUpdated,
                    ),
                    size: 164,
                    fit: BoxFit.contain,
                    borderRadius: 8,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Scan & bayar sesuai nominal ke QRIS AcPair di atas melalui mobile banking atau e-wallet.',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF64748B),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F9FF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFBAE6FD)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Status pembayaran akan dikonfirmasi manual oleh teknisi setelah Anda membayar. Jika mengalami kesulitan scan, pembayaran dan konfirmasi dapat dikoordinasikan langsung dengan teknisi.',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0369A1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _savingQrisOrderIds.contains(order.id)
                        ? null
                        : () => _handleSaveQris(
                              order: order,
                              onSheetUpdated: onSheetUpdated,
                            ),
                    icon: _savingQrisOrderIds.contains(order.id)
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Icon(Icons.download_rounded, size: 17),
                    label: Text(
                      _savingQrisOrderIds.contains(order.id)
                          ? 'Menyimpan QRIS...'
                          : 'Simpan QRIS',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF006699),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isLoading
                        ? null
                        : () => _handleRefreshPaymentStatus(
                              onSheetUpdated: onSheetUpdated,
                            ),
                    icon: const Icon(Icons.refresh_rounded, size: 17),
                    label: const Text(
                      'Muat Ulang Status Pembayaran',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF006699),
                      side: const BorderSide(color: Color(0xFFBAE6FD)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF86EFAC)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_rounded,
                  color: Color(0xFF15803D),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.transactionId != null
                            ? 'Lunas (settlement)'
                            : 'Status Tagihan: LUNAS (settlement)',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF14532D),
                        ),
                      ),
                      if (order.transactionId != null)
                        Text(
                          'ID Transaksi: ${order.transactionId}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF166534),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // B. Form Beri Rating & Ulasan (Hanya setelah lunas & belum dinilai)
          if (!order.isRated)
            _OrderRatingFormCard(
              order: order,
              onSubmit: (skor, ulasan) => _handleSubmitRating(
                order: order,
                skor: skor,
                ulasan: ulasan,
                onSheetUpdated: onSheetUpdated,
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.stars_rounded,
                    color: Color(0xFFF59E0B),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Rating & Ulasan Telah Dikirim (${order.ratingSkor ?? 5}/5 ★)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: const Color(0xFF0077C8)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCostRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final inProcessCount = _inProcessOrders.length;
    final historyCount = _historyOrders.length;
    final visibleOrders = _visibleOrders;

    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Top App Bar
                ValueListenableBuilder<int>(
                  valueListenable: ApiService.unreadNotificationCount,
                  builder: (context, unreadCount, _) => HomeTopBar(
                    backgroundColor: Colors.white,
                    customerName: _customerName,
                    fotoProfil: _fotoProfil,
                    notificationCount: unreadCount > 0
                        ? unreadCount
                        : widget.notificationCount,
                    onNotificationTap: () {
                      if (widget.onOpenNotifications != null) {
                        widget.onOpenNotifications!();
                        return;
                      }
                      _openFallbackNotificationsSheet();
                    },
                    onProfileTap: () {
                      if (widget.onOpenProfile != null) {
                        widget.onOpenProfile!();
                      }
                    },
                  ),
                ),

                // 2. Header Section
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  color: Colors.white,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                      InkWell(
                        onTap: _isLoading ? null : _fetchOrders,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFDBEAFE)),
                          ),
                          child: _isLoading
                              ? const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF0077C8),
                                  ),
                                )
                              : const Icon(
                                  Icons.refresh_rounded,
                                  color: Color(0xFF0077C8),
                                  size: 20,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                const SizedBox(height: 12),

                // 3. Segmented Tab Bar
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

                // 4. Orders List Content
                Expanded(
                  child: Container(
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
                    child: RefreshIndicator(
                      onRefresh: _fetchOrders,
                      color: AppColors.primary,
                      child: _buildOrdersContent(visibleOrders),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOrdersContent(List<CustomerOrderModel> orders) {
    if (_isLoading && _orders.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 90),
          Center(
            child: Column(
              children: [
                CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.primaryBlue,
                ),
                SizedBox(height: 12),
                Text(
                  'Memuat daftar pesanan Anda...',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (_errorMessage != null && _orders.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 36,
                  color: Color(0xFFDC2626),
                ),
                const SizedBox(height: 10),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF991B1B),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _fetchOrders,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Coba Lagi'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF005D9E),
                    foregroundColor: Colors.white,
                    elevation: 0,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (orders.isEmpty) {
      final emptyTitle = _selectedTabIndex == 0
          ? 'Belum ada pesanan aktif'
          : _selectedTabIndex == 1
              ? 'Belum ada riwayat pesanan selesai'
              : 'Belum ada pesanan servis AC';

      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEFF6FF),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.assignment_outlined,
                    size: 28,
                    color: Color(0xFF0077C8),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  emptyTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Pesan layanan cuci atau servis AC sekarang untuk mendapatkan teknisi ACPair terdekat.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF64748B),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _handleBookNewService,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Pesan Servis Sekarang'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0077C8),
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
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _buildOrderCard(orders[index]),
    );
  }

  Widget _buildOrderCard(CustomerOrderModel order) {
    final temuanList = _temuanByOrder[order.id] ?? const [];

    return InkWell(
      onTap: () => _openOrderDetailSheet(order),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: order.isActive
                ? const Color(0xFFBFDBFE)
                : const Color(0xFFE2E8F0),
            width: 1.2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x060F172A),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Order ID + Status Badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        order.orderCode,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0077C8),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '(${order.status})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: order.statusBadgeBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    order.statusDisplayLabel,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: order.statusBadgeText,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Row 2: Nama Layanan
            Text(
              order.namaLayanan,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),

            const SizedBox(height: 8),

            // Row 3: Jadwal
            Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 15,
                  color: Color(0xFF64748B),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.formattedJadwal,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 5),

            // Row 4: Alamat
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.alamatDetail,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 5),

            // Row 5: Teknisi
            Row(
              children: [
                const Icon(
                  Icons.engineering_outlined,
                  size: 15,
                  color: Color(0xFF64748B),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.waitingBroadcastSubtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            // Kartu Temuan Tambahan langsung di Kartu Pesanan (Jika ada)
            if (temuanList.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildTemuanSection(
                order: order,
                temuanList: temuanList,
              ),
            ],

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, color: Color(0xFFE2E8F0)),
            ),

            // Row 6: Rincian Biaya Utama, Tambahan & Total Biaya
            if (order.biayaTambahanTotal > 0) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Biaya Utama',
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    order.formattedBiayaUtama,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Biaya Tambahan Disetujui',
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    order.formattedBiayaTambahan,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFB45309),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Biaya',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          order.formattedBiayaFinal,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF006699),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Row(
                  children: [
                    if (order.metodePembayaran != null)
                      Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          order.metodePembayaran!.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                    const Text(
                      'Detail',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0077C8),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: Color(0xFF0077C8),
                    ),
                  ],
                ),
              ],
            ),

            // Bagian Pembayaran QRIS & Rating langsung pada pesanan selesai
            if (order.isCompleted) ...[
              const SizedBox(height: 12),
              _buildCompletedPaymentAndRatingSection(order: order),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrderRatingFormCard extends StatefulWidget {
  final CustomerOrderModel order;
  final Future<bool> Function(int skor, String ulasan) onSubmit;

  const _OrderRatingFormCard({
    required this.order,
    required this.onSubmit,
  });

  @override
  State<_OrderRatingFormCard> createState() => _OrderRatingFormCardState();
}

class _OrderRatingFormCardState extends State<_OrderRatingFormCard> {
  int _selectedStars = 5;
  final TextEditingController _ulasanController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _ulasanController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    await widget.onSubmit(_selectedStars, _ulasanController.text);
    if (mounted) {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 20),
              SizedBox(width: 6),
              Text(
                'Beri Rating & Ulasan',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final starValue = index + 1;
              final isSelected = starValue <= _selectedStars;
              return IconButton(
                key: ValueKey('rating_star_${widget.order.id}_$starValue'),
                onPressed: _isSubmitting
                    ? null
                    : () => setState(() => _selectedStars = starValue),
                icon: Icon(
                  isSelected
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: const Color(0xFFF59E0B),
                  size: 30,
                ),
                tooltip: '$starValue Bintang',
              );
            }),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _ulasanController,
            enabled: !_isSubmitting,
            maxLines: 2,
            style: const TextStyle(fontSize: 12.5),
            decoration: InputDecoration(
              hintText: 'Tulis ulasan pengerjaan teknisi...',
              hintStyle: const TextStyle(
                fontSize: 12,
                color: Color(0xFF94A3B8),
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF005D9E),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Kirim Rating & Ulasan',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
