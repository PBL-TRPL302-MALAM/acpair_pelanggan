import 'package:flutter/material.dart';
import '../../models/layanan_model.dart';
import '../../models/order_booking_model.dart';
import '../../models/unit_ac_model.dart';
import '../../services/api_service.dart';
import '../../services/location_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_modal_sheet.dart';
import '../main_navigation_shell.dart';
import '../profile/customer_profile_screen.dart';
import 'steps/order_step1_unit_view.dart';
import 'steps/order_step2_complaint_view.dart';
import 'steps/order_step3_summary_view.dart';
import 'widgets/order_bottom_action_bar.dart';
import 'widgets/order_step_indicator.dart';

class OrderBookingWizardScreen extends StatefulWidget {
  final int initialStep;
  final int? initialLayananId;
  final int? initialServiceId;
  final String? initialCategoryTitle;
  final int? initialUnitAcId;
  final LayananModel? initialService;
  final LayananModel? selectedService;

  const OrderBookingWizardScreen({
    super.key,
    this.initialStep = 1,
    this.initialLayananId,
    this.initialServiceId,
    this.initialCategoryTitle,
    this.initialUnitAcId,
    this.initialService,
    this.selectedService,
  });

  @override
  State<OrderBookingWizardScreen> createState() =>
      _OrderBookingWizardScreenState();
}

class _OrderBookingWizardScreenState extends State<OrderBookingWizardScreen> {
  late int _currentStep;
  late final OrderBookingState _state;

  List<LayananModel> _layananList = [];
  bool _isLoadingLayanan = true;
  String? _layananError;

  List<UnitAcModel> _unitAcList = [];
  bool _isLoadingUnits = true;
  String? _unitsError;

  String _pelangganId = '';
  bool _isSubmitting = false;

  int? get _targetServiceId =>
      widget.initialServiceId ??
      widget.initialLayananId ??
      widget.selectedService?.id ??
      widget.initialService?.id;

  LayananModel? get _initialService =>
      widget.selectedService ?? widget.initialService;

  @override
  void initState() {
    super.initState();
    _currentStep = widget.initialStep;
    _state = OrderBookingState(
      selectedLayanan: _initialService,
    );
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    _pelangganId = (await ApiService.getUserId() ?? '').trim();

    await Future.wait([
      _fetchLayanan(),
      _fetchUnitAc(),
      _loadSavedProfileLocation(),
    ]);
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

        if (items.isNotEmpty) {
          LayananModel? matched;
          final targetId = _targetServiceId;
          if (targetId != null) {
            for (final item in items) {
              if (item.id == targetId) {
                matched = item;
                break;
              }
            }
          }
          if (matched == null &&
              widget.initialCategoryTitle != null &&
              widget.initialCategoryTitle!.trim().isNotEmpty) {
            final q = widget.initialCategoryTitle!.trim().toLowerCase();
            for (final item in items) {
              if (item.nama.toLowerCase() == q ||
                  item.nama.toLowerCase().contains(q) ||
                  q.contains(item.nama.toLowerCase())) {
                matched = item;
                break;
              }
            }
          }
          if (matched == null && _state.selectedLayanan != null) {
            for (final item in items) {
              if (item.id == _state.selectedLayanan!.id) {
                matched = item;
                break;
              }
            }
          }

          // Otomatis set layanan tersebut sebagai pilihan aktif jika ada layanan awal yang dikirim.
          // Hanya gunakan layanan pertama sebagai default jika tidak ada layanan yang dikirim.
          if (matched != null) {
            _state.selectedLayanan = matched;
          } else if (_state.selectedLayanan == null) {
            _state.selectedLayanan = items.first;
          }
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingLayanan = false;
        _layananError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _fetchUnitAc() async {
    if (_pelangganId.isEmpty) {
      if (mounted) {
        setState(() {
          _unitAcList = [];
          _isLoadingUnits = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isLoadingUnits = true;
        _unitsError = null;
      });
    }

    try {
      final units = await ApiService.getUnitAc(_pelangganId);
      if (!mounted) return;
      setState(() {
        _unitAcList = units;
        _isLoadingUnits = false;
        _unitsError = null;

        if (_state.selectedUnitAc == null && units.isNotEmpty) {
          if (widget.initialUnitAcId != null) {
            for (final u in units) {
              if (u.id == widget.initialUnitAcId) {
                _state.selectedUnitAc = u;
                break;
              }
            }
          }
          _state.selectedUnitAc ??= units.first;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingUnits = false;
        _unitsError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadSavedProfileLocation() async {
    // 1. Baca dari SharedPreferences terlebih dahulu
    try {
      final savedLoc = await ApiService.getSavedLocationData();
      final savedAlamat = (savedLoc['saved_alamat'] as String? ?? '').trim();
      final savedLat = savedLoc['saved_lat'] as double?;
      final savedLng = savedLoc['saved_lng'] as double?;

      if (mounted &&
          (savedAlamat.isNotEmpty || savedLat != null || savedLng != null)) {
        setState(() {
          if (savedAlamat.isNotEmpty) _state.addressDetail = savedAlamat;
          if (savedLat != null) _state.lokasiLat = savedLat;
          if (savedLng != null) _state.lokasiLng = savedLng;
        });
      }
    } catch (_) {
      // Abaikan jika cache lokal belum ada
    }

    // 2. Sinkronkan dengan GET /pelanggan/{id}/profil dari backend
    if (_pelangganId.isNotEmpty) {
      final res = await ApiService.getPelangganProfil(_pelangganId);
      if (mounted && res['success'] == true && res['data'] is Map) {
        final data = res['data'] as Map<String, dynamic>;
        final alamat = (data['alamat_detail'] ?? '').toString().trim();
        final lat = data['lokasi_lat'] as double?;
        final lng = data['lokasi_lng'] as double?;

        setState(() {
          if (alamat.isNotEmpty) _state.addressDetail = alamat;
          if (lat != null) _state.lokasiLat = lat;
          if (lng != null) _state.lokasiLng = lng;
        });
      }
    }

    // 3. Jika alamat masih kosong, reverse geocode koordinat aktif (default Batam)
    if (_state.addressDetail.trim().isEmpty) {
      final resolved = await LocationService.getAddressFromCoordinates(
        _state.lokasiLat,
        _state.lokasiLng,
      );
      if (mounted && _state.addressDetail.trim().isEmpty) {
        setState(() => _state.addressDetail = resolved);
      }
    }
  }

  Future<void> _openProfileAddressSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: const Text(
              'Pengaturan Alamat & Profil',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            backgroundColor: Colors.white,
            foregroundColor: AppColors.textHeadline,
            elevation: 0.5,
          ),
          body: const CustomerProfileScreen(),
        ),
      ),
    );
    if (!mounted) return;
    await _loadSavedProfileLocation();
  }

  void _showSnack(String message, {Color backgroundColor = AppColors.error}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openAddUnitDialog() {
    const jenisOptions = [
      'Split Wall',
      'Cassette',
      'Floor Standing',
      'Inverter Smart',
    ];
    const pkOptions = ['0.5 PK', '0.75 PK', '1 PK', '1.5 PK', '2 PK'];

    String selectedJenis = jenisOptions.first;
    String selectedPk = '1 PK';
    final brandCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          title: const AppDialogTitle(
            title: 'Tambah Unit AC Baru',
            subtitle: 'Daftarkan detail unit untuk servis lebih cepat',
            icon: Icons.ac_unit_rounded,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedJenis,
                  decoration: appDialogInputDecoration(
                    labelText: 'Jenis AC *',
                    prefixIcon: Icons.ac_unit_rounded,
                  ),
                  items: jenisOptions
                      .map((j) => DropdownMenuItem(value: j, child: Text(j)))
                      .toList(),
                  onChanged: isSaving
                      ? null
                      : (val) {
                          if (val != null) {
                            setDialogState(() => selectedJenis = val);
                          }
                        },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: brandCtrl,
                  enabled: !isSaving,
                  decoration: appDialogInputDecoration(
                    labelText: 'Merek AC *',
                    hintText: 'Contoh: Daikin, Panasonic, Sharp',
                    prefixIcon: Icons.branding_watermark_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedPk,
                  decoration: appDialogInputDecoration(
                    labelText: 'Kapasitas PK *',
                    prefixIcon: Icons.speed_rounded,
                  ),
                  items: pkOptions
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: isSaving
                      ? null
                      : (val) {
                          if (val != null) {
                            setDialogState(() => selectedPk = val);
                          }
                        },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  enabled: !isSaving,
                  maxLines: 2,
                  decoration: appDialogInputDecoration(
                    labelText: 'Catatan (Opsional)',
                    hintText: 'Contoh: Kamar Utama Lantai 2',
                    prefixIcon: Icons.notes_rounded,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isSaving ? null : () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Batal',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                            final merek = brandCtrl.text.trim();
                            if (merek.isEmpty) {
                              _showSnack('Silakan masukkan merek AC.');
                              return;
                            }
                            if (_pelangganId.isEmpty) {
                              if (ctx.mounted) Navigator.pop(ctx);
                              _showSnack(
                                'Sesi pelanggan tidak ditemukan. Silakan masuk kembali.',
                              );
                              return;
                            }

                            setDialogState(() => isSaving = true);
                            final res = await ApiService.createUnitAc(
                              pelangganId: _pelangganId,
                              jenisAc: selectedJenis,
                              merek: merek,
                              kapasitasPk: selectedPk,
                              catatan: noteCtrl.text.trim(),
                            );
                            if (!ctx.mounted) return;
                            setDialogState(() => isSaving = false);

                            if (res['success'] == true) {
                              final unit = res['data'] as UnitAcModel?;
                              if (mounted && unit != null) {
                                setState(() {
                                  _unitAcList = [unit, ..._unitAcList];
                                  _state.selectedUnitAc = unit;
                                });
                              }
                              Navigator.pop(ctx);
                              if (mounted) {
                                _showSnack(
                                  'Unit AC berhasil ditambahkan!',
                                  backgroundColor: AppColors.success,
                                );
                              }
                            } else {
                              _showSnack(
                                (res['message'] ?? 'Gagal menambahkan unit AC.')
                                    .toString(),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text(
                            'Simpan',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitOrder() async {
    if (_isSubmitting) return;

    final layanan = _state.selectedLayanan;
    if (layanan == null) {
      _showSnack('Silakan pilih layanan servis AC terlebih dahulu.');
      setState(() => _currentStep = 1);
      return;
    }

    final alamat = _state.addressDetail.trim();
    if (alamat.isEmpty) {
      _showSnack('Silakan tentukan alamat lokasi servis terlebih dahulu.');
      return;
    }

    final pelangganIdInt = int.tryParse(_pelangganId);
    if (pelangganIdInt == null || pelangganIdInt <= 0) {
      _showSnack('Sesi pengguna tidak valid. Silakan masuk kembali.');
      return;
    }

    setState(() => _isSubmitting = true);

    final result = await ApiService.createOrder(
      pelangganId: pelangganIdInt,
      layananId: layanan.id,
      unitAcId: _state.selectedUnitAc?.id,
      lokasiLat: _state.lokasiLat,
      lokasiLng: _state.lokasiLng,
      alamatDetail: alamat,
      jadwal: _state.jadwalForApi,
      metodePembayaran: _state.paymentMethodCode,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      final apiMessage = (result['message'] ?? '').toString().trim();
      final messenger = ScaffoldMessenger.of(context);
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            apiMessage.isNotEmpty
                ? apiMessage
                : 'Pesanan berhasil dibuat, mencari teknisi terdekat',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const MainNavigationShell(initialIndex: 1),
        ),
        (route) => false,
      );
    } else {
      final msg = (result['message'] ?? '').toString().trim();
      _showSnack(
        msg.isNotEmpty ? msg : 'Gagal membuat pesanan. Silakan coba lagi.',
      );
    }
  }

  void _handleNextStep() {
    if (_isSubmitting) return;

    if (_currentStep == 1) {
      if (_state.selectedLayanan == null) {
        _showSnack('Silakan pilih salah satu layanan AC terlebih dahulu.');
        return;
      }
      setState(() => _currentStep = 2);
    } else if (_currentStep == 2) {
      setState(() => _currentStep = 3);
    } else if (_currentStep == 3) {
      _submitOrder();
    }
  }

  void _handleBack() {
    if (_isSubmitting) return;
    if (_currentStep > 1) {
      setState(() => _currentStep--);
    } else {
      Navigator.pop(context);
    }
  }

  String get _buttonText {
    switch (_currentStep) {
      case 1:
        return 'Lanjut ke Jadwal';
      case 2:
        return 'Lanjut ke Rincian';
      case 3:
      default:
        return 'Konfirmasi Pesanan';
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentStep == 1 && !_isSubmitting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentStep > 1 && !_isSubmitting) {
          setState(() => _currentStep--);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.pageBackground,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // 1. Fixed Header Top Bar
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: Colors.white,
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: Color(0xFF1E293B),
                      ),
                      onPressed: _handleBack,
                      tooltip: 'Kembali',
                    ),
                    const SizedBox(width: 4),
                    Container(
                      width: 32,
                      height: 32,
                      padding: const EdgeInsets.all(2),
                      child: Image.asset(
                        'icon/logo-removebg-preview.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                          Icons.ac_unit,
                          size: 24,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Pesan Servis AC',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.brandTitle,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),

              // 2. 3-Step Progress Indicator
              OrderStepIndicator(
                currentStep: _currentStep,
                onStepTap: (step) {
                  if (_isSubmitting) return;
                  if (step > 1 && _state.selectedLayanan == null) {
                    _showSnack('Pilih layanan terlebih dahulu.');
                    return;
                  }
                  setState(() => _currentStep = step);
                },
              ),

              const Divider(height: 1, color: Color(0xFFE2E8F0)),

              // 3. Step Body View
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, animation) {
                    return SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.04, 0),
                        end: Offset.zero,
                      ).animate(
                        CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                        ),
                      ),
                      child: FadeTransition(opacity: animation, child: child),
                    );
                  },
                  child: _buildCurrentStepView(),
                ),
              ),

              // 4. Sticky Bottom Action Bar
              OrderBottomActionBar(
                formattedPrice: _state.formattedTotal,
                buttonText: _buttonText,
                isEnabled: !_isLoadingLayanan && _state.selectedLayanan != null,
                isLoading: _isSubmitting,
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
          layananList: _layananList,
          isLoadingLayanan: _isLoadingLayanan,
          layananError: _layananError,
          onRetryLayanan: _fetchLayanan,
          unitAcList: _unitAcList,
          isLoadingUnits: _isLoadingUnits,
          unitsError: _unitsError,
          onRetryUnits: _fetchUnitAc,
          onAddUnitTap: _openAddUnitDialog,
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
          onChangeAddressTap: _openProfileAddressSettings,
        );
    }
  }
}
