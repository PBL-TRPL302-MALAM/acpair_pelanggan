import 'package:flutter/material.dart';
import '../../../data/order_manager.dart';
import '../../../models/activity_order_model.dart';
import 'activity_arrived_view.dart';
import 'activity_completed_view.dart';
import 'activity_en_route_view.dart';
import 'activity_in_progress_view.dart';
import '../widgets/activity_top_bar.dart';
import '../../payment/qris_payment_screen.dart';
import '../../../models/qris_payment_model.dart';

class ActivityLiveTrackingSheet extends StatefulWidget {
  final ActivityOrderState initialStage;
  final VoidCallback? onOrderFinished;

  const ActivityLiveTrackingSheet({
    super.key,
    this.initialStage = ActivityOrderState.enRoute,
    this.onOrderFinished,
  });

  @override
  State<ActivityLiveTrackingSheet> createState() =>
      _ActivityLiveTrackingSheetState();
}

class _ActivityLiveTrackingSheetState extends State<ActivityLiveTrackingSheet> {
  late ActivityOrderState _currentStage;
  late ActivityOrderModel _order;
  final ScrollController _scrollController = ScrollController();
  double _scrollProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _currentStage = widget.initialStage;
    _order = const ActivityOrderModel();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final progress = (_scrollController.offset / 50.0).clamp(0.0, 1.0);
    if ((progress - _scrollProgress).abs() > 0.01) {
      setState(() => _scrollProgress = progress);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _handleApproveAddition() {
    setState(() {
      _order = _order.copyWith(
        isAdditionApproved: true,
        isAdditionRejected: false,
      );
    });
    _showFeedback(
      'Biaya tambahan Rp 125.000 disetujui & ditambahkan ke rincian invoice.',
    );
  }

  void _handleRejectAddition() {
    setState(() {
      _order = _order.copyWith(
        isAdditionApproved: false,
        isAdditionRejected: true,
      );
    });
    _showFeedback(
      'Biaya tambahan ditolak. Teknisi tetap melanjutkan paket servis awal.',
    );
  }

  void _handleProceedToPayment([int rating = 5, int tipAmount = 0]) {
    final basePrice = _order.originalPrice +
        (_order.isAdditionApproved ? _order.additionalFee : 0);
    final totalAmount = basePrice + tipAmount;
    final amountStr = totalAmount.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
        );
    final paymentData = QrisPaymentModel(
      orderId: _order.orderCode.replaceAll('#', ''),
      grossAmount: totalAmount,
      formattedAmount: 'Rp $amountStr',
      expiryTime: DateTime.now().add(const Duration(minutes: 15)),
      transactionStatus: 'pending',
      customerRating: rating,
      tipAmount: tipAmount,
      serviceTitle: _order.serviceTitle,
      technicianName: _order.technicianName,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => QrisPaymentScreen(
          paymentData: paymentData,
          onPaymentSuccess: () {
            Navigator.pop(context); // Close tracking sheet
            OrderManager.cancelOrder();
            if (widget.onOrderFinished != null) {
              widget.onOrderFinished!();
            }
          },
        ),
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
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Pelacakan Servis Live',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            Text(
              'Pesanan Aktif #KT-88421',
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(40),
          child: _buildStageSwitcherBar(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: _buildStageContent(),
          ),
        ),
      ),
    );
  }

  Widget _buildStageContent() {
    switch (_currentStage) {
      case ActivityOrderState.enRoute:
        return ActivityEnRouteView(
          order: _order,
          onBackTap: () => Navigator.pop(context),
          onChatTap: () => _showFeedback('Menghubungi Mas Adi via WhatsApp...'),
          onCallTap: () => _showFeedback('Menghubungi Mas Adi via telepon...'),
          onHelpTap: () => _showFeedback('Membuka pusat bantuan ACPair.'),
        );
      case ActivityOrderState.arrived:
        return Column(
          children: [
            ActivityTopBar(
              scrollProgress: _scrollProgress,
              onProfileTap: () => _showFeedback('Profil akun pelanggan.'),
            ),
            Expanded(
              child: ActivityArrivedView(
                order: _order,
                onChatTap: () =>
                    _showFeedback('Menghubungi Mas Adi via WhatsApp...'),
                onCallTap: () =>
                    _showFeedback('Menghubungi Mas Adi via telepon...'),
                onHelpTap: () =>
                    _showFeedback('Membuka pusat bantuan gerbang/satpam.'),
              ),
            ),
          ],
        );
      case ActivityOrderState.inProgress:
        return Column(
          children: [
            ActivityTopBar(
              scrollProgress: _scrollProgress,
              onProfileTap: () => _showFeedback('Profil akun pelanggan.'),
            ),
            Expanded(
              child: ActivityInProgressView(
                order: _order,
                onApproveAddition: _handleApproveAddition,
                onRejectAddition: _handleRejectAddition,
                onChatTap: () =>
                    _showFeedback('Menghubungi teknisi di ruangan...'),
              ),
            ),
          ],
        );
      case ActivityOrderState.completed:
        return Column(
          children: [
            ActivityTopBar(
              scrollProgress: _scrollProgress,
              onProfileTap: () => _showFeedback('Profil akun pelanggan.'),
            ),
            Expanded(
              child: ActivityCompletedView(
                order: _order,
                onCompleteAndReview: () => _handleProceedToPayment(),
                onProceedToPayment: (rating, tip) =>
                    _handleProceedToPayment(rating, tip),
                onChatTap: () =>
                    _showFeedback('Menghubungi Mas Adi via WhatsApp...'),
                onPolicyTap: () =>
                    _showFeedback('Ketentuan garansi 30 hari ACPair.'),
              ),
            ),
          ],
        );
    }
  }

  Widget _buildStageSwitcherBar() {
    return Container(
      width: double.infinity,
      color: const Color(0xFF0F172A),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            _buildStageTab('1. Rute Tracking', ActivityOrderState.enRoute),
            const SizedBox(width: 6),
            _buildStageTab('2. Tiba Lokasi', ActivityOrderState.arrived),
            const SizedBox(width: 6),
            _buildStageTab('3. Dikerjakan', ActivityOrderState.inProgress),
            const SizedBox(width: 6),
            _buildStageTab('4. Selesai', ActivityOrderState.completed),
          ],
        ),
      ),
    );
  }

  Widget _buildStageTab(String title, ActivityOrderState stage) {
    final isSelected = _currentStage == stage;
    return InkWell(
      onTap: () => setState(() => _currentStage = stage),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0077C8) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 10,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }
}
