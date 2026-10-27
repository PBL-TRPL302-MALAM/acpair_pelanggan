import 'package:flutter/material.dart';
import '../../data/order_manager.dart';
import '../../data/mock_home_data.dart';
import '../../models/order_booking_model.dart';
import '../../theme/app_colors.dart';
import 'steps/order_step1_unit_view.dart';
import 'steps/order_step2_complaint_view.dart';
import 'steps/order_step3_summary_view.dart';
import 'technician_matching_screen.dart';
import 'widgets/order_bottom_action_bar.dart';
import 'widgets/order_step_indicator.dart';

class OrderBookingWizardScreen extends StatefulWidget {
  final int initialStep;
  final String? initialCategoryTitle;

  const OrderBookingWizardScreen({
    super.key,
    this.initialStep = 1,
    this.initialCategoryTitle,
  });

  @override
  State<OrderBookingWizardScreen> createState() =>
      _OrderBookingWizardScreenState();
}

class _OrderBookingWizardScreenState extends State<OrderBookingWizardScreen> {
  late int _currentStep;
  late final OrderBookingState _state;

  @override
  void initState() {
    super.initState();
    _currentStep = widget.initialStep;
    _state = OrderBookingState();
  }

  void _handleNextStep() {
    if (_currentStep == 1) {
      setState(() => _currentStep = 2);
    } else if (_currentStep == 2) {
      setState(() => _currentStep = 3);
    } else if (_currentStep == 3) {
      // Set order aktif sebelum navigasi agar state tersimpan rapi
      OrderManager.startSearchingOrder(
        customOrder: ActiveOrderModel(
          orderId: 'KT-88421',
          serviceTitle: 'Cuci AC ${_state.unitCount} Unit',
          serviceDetail:
              '${_state.unitCount}x Cuci AC ${_state.selectedBrand} ${_state.selectedPk} • ${_state.formattedTotal} (Bayar di Akhir)',
          technicianName: 'Mas Adi Nugroho',
          technicianRating: 4.9,
          vehiclePlate: 'Vario B 4921 TXC',
          certification: 'Mitra BNSP',
          etaMinutes: 12,
          etaTime: '14:15 WIB',
          stepIndex: 1,
        ),
      );

      // Navigate to Technician Matching Screen with Gojek-style slide-up transition
      Navigator.push(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 350),
          pageBuilder: (context, animation, secondaryAnimation) =>
              TechnicianMatchingScreen(orderState: _state),
          transitionsBuilder:
              (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.0, 0.15),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.fastOutSlowIn,
              )),
              child: FadeTransition(opacity: animation, child: child),
            );
          },
        ),
      );
    }
  }

  void _handleBack() {
    if (_currentStep > 1) {
      setState(() => _currentStep--);
    } else {
      Navigator.pop(context);
    }
  }

  String get _buttonText {
    switch (_currentStep) {
      case 1:
        return 'Lanjut ke Keluhan';
      case 2:
        return 'Lanjut ke Rincian';
      case 3:
      default:
        return 'Lakukan Pencarian Teknisi';
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentStep == 1,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentStep > 1) {
          setState(() => _currentStep--);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // 1. Fixed Header Top Bar (Tanpa tombol alamat, persis Foto 1/3/4)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: Colors.white,
                child: Row(
                  children: [
                    // Back button
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          size: 18, color: Color(0xFF1E293B)),
                      onPressed: _handleBack,
                      tooltip: 'Kembali',
                    ),
                    const SizedBox(width: 4),

                    // Logo + Brand
                    Container(
                      width: 32,
                      height: 32,
                      padding: const EdgeInsets.all(2),
                      child: Image.asset(
                        'icon/logo-removebg-preview.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(Icons.ac_unit,
                                size: 24, color: AppColors.primaryBlue),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'ACPAIR',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF006699),
                        letterSpacing: 0.5,
                      ),
                    ),

                    const Spacer(),

                    // Notification Bell with Red Badge
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Icon(Icons.notifications_none_rounded,
                              size: 20, color: Color(0xFF334155)),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: Color(0xFFEF4444),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),

                    // User Profile Avatar with Online Dot
                    Stack(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: const Color(0xFFBEDBFE), width: 1.5),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'icon/customer_avatar.jpg',
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(Icons.person,
                                      color: Color(0xFF64748B)),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981),
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 2. 3-Step Progress Indicator
              OrderStepIndicator(
                currentStep: _currentStep,
                onStepTap: (step) => setState(() => _currentStep = step),
              ),

              const Divider(height: 1, color: Color(0xFFE2E8F0)),

              // 3. Step Body View with smooth slide & fade transitions
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, animation) {
                    return SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.04, 0),
                        end: Offset.zero,
                      ).animate(CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      )),
                      child: FadeTransition(
                        opacity: animation,
                        child: child,
                      ),
                    );
                  },
                  child: _buildCurrentStepView(),
                ),
              ),

              // 4. Sticky Bottom Action Bar
              OrderBottomActionBar(
                formattedPrice: _state.formattedTotal,
                buttonText: _buttonText,
                onButtonPressed: _handleNextStep,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStepView() {
    switch (_currentStep) {
      case 1:
        return OrderStep1UnitView(
          key: const ValueKey(1),
          state: _state,
          onStateChanged: () => setState(() {}),
        );
      case 2:
        return OrderStep2ComplaintView(
          key: const ValueKey(2),
          state: _state,
          onStateChanged: () => setState(() {}),
          onEditUnitTap: () => setState(() => _currentStep = 1),
        );
      case 3:
      default:
        return OrderStep3SummaryView(
          key: const ValueKey(3),
          state: _state,
          onStateChanged: () => setState(() {}),
        );
    }
  }
}
