import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../../../models/layanan_model.dart';
import '../../../models/order_booking_model.dart';
import '../../../services/location_service.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/animated_tap_feedback.dart';
import '../../../widgets/interactive_map_preview.dart';

class OrderStep3SummaryView extends StatefulWidget {
  final OrderBookingState state;
  final VoidCallback onStateChanged;
  final VoidCallback? onChangeAddressTap;
  final bool showManualGpsButton;

  const OrderStep3SummaryView({
    super.key,
    required this.state,
    required this.onStateChanged,
    this.onChangeAddressTap,
    this.showManualGpsButton = false,
  });

  @override
  State<OrderStep3SummaryView> createState() => _OrderStep3SummaryViewState();
}

class _OrderStep3SummaryViewState extends State<OrderStep3SummaryView> {
  bool _isGeocoding = false;
  bool _isLoadingGps = false;
  int _geocodeTicket = 0;

  OrderBookingState get state => widget.state;

  Future<void> _updateLocationFromPin(LatLng point) async {
    final ticket = ++_geocodeTicket;
    setState(() {
      state.lokasiLat = point.latitude;
      state.lokasiLng = point.longitude;
      _isGeocoding = true;
    });
    widget.onStateChanged();

    final address = await LocationService.getAddressFromCoordinates(
      point.latitude,
      point.longitude,
    );

    if (!mounted || ticket != _geocodeTicket) return;
    setState(() {
      state.addressDetail = address;
      _isGeocoding = false;
    });
    widget.onStateChanged();
  }

  Future<void> _detectCurrentGps() async {
    if (_isLoadingGps) return;
    setState(() => _isLoadingGps = true);

    try {
      final pos = await LocationService.getCurrentPosition();
      if (!mounted) return;
      await _updateLocationFromPin(LatLng(pos.latitude, pos.longitude));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoadingGps = false);
      }
    }
  }

  Future<void> _openFullscreenMap() async {
    final picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => FullscreenMapPickerScreen(
          initialLocation: LatLng(state.lokasiLat, state.lokasiLng),
          pinLabel: 'Lokasi Servis AC',
        ),
      ),
    );
    if (picked != null && mounted) {
      await _updateLocationFromPin(picked);
    }
  }

  String _formatCleanAddress(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final seen = <String>{};
    final parts = <String>[];
    for (final segment in trimmed.split(',')) {
      final clean = segment.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (clean.isEmpty) continue;
      final key = clean.toLowerCase();
      if (seen.add(key)) {
        parts.add(clean);
      }
    }
    return parts.join(', ');
  }

  void _handleChangeAddressTap(BuildContext context) {
    if (widget.onChangeAddressTap != null) {
      widget.onChangeAddressTap!();
      return;
    }
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Perubahan alamat dilakukan melalui menu Pengaturan / Profil.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          _buildServiceSummaryCard(),
          const SizedBox(height: 16),
          _buildLocationCard(context),
          const SizedBox(height: 16),
          _buildPaymentCard(),
          const SizedBox(height: 16),
          _buildPriceBreakdownCard(),
        ],
      ),
    );
  }

  Widget _buildServiceSummaryCard() {
    final layanan = state.selectedLayanan;
    final unit = state.selectedUnitAc;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Color(0xFF006699),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Ringkasan Servis',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textHeadline,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: kategoriStyle(layanan?.kategori).backgroundColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        kategoriStyle(layanan?.kategori).icon,
                        size: 18,
                        color: kategoriStyle(layanan?.kategori).accentColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            layanan?.nama ?? 'Layanan AC',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            unit != null
                                ? unit.fullLabel
                                : 'Unit AC Umum (tidak ditentukan)',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (layanan != null && layanan.deskripsi.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    layanan.deskripsi,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  size: 18,
                  color: Color(0xFF006699),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Jadwal Kedatangan',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      Text(
                        state.formattedEffectiveSchedule,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(BuildContext context) {
    final currentLatLng = LatLng(state.lokasiLat, state.lokasiLng);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: Color(0xFF006699),
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Lokasi Servis',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textHeadline,
                  ),
                ),
              ),
              AnimatedTapFeedback(
                scaleFactor: 0.92,
                onTap: () => _handleChangeAddressTap(context),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    children: [
                      Icon(
                        Icons.settings_outlined,
                        size: 14,
                        color: Color(0xFF006699),
                      ),
                      SizedBox(width: 3),
                      Text(
                        'Ubah Alamat',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF006699),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            widget.showManualGpsButton
                ? 'Menggunakan alamat tersimpan. Geser peta atau gunakan GPS jika perlu.'
                : 'Menggunakan alamat tersimpan di profil. Ubah alamat melalui Pengaturan Profil.',
            style: const TextStyle(
              fontSize: 11.5,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 12),

          // Reusable Interactive OpenStreetMap Widget
          InteractiveMapPreview(
            initialLocation: currentLatLng,
            selectedLocation: currentLatLng,
            height: 200,
            pinLabel: 'Lokasi Servis AC',
            interactive: widget.showManualGpsButton,
            showGpsButton: widget.showManualGpsButton,
            showFullscreenButton: widget.showManualGpsButton,
            isLoadingGps: _isLoadingGps,
            onLocationChanged:
                widget.showManualGpsButton ? _updateLocationFromPin : null,
            onGpsPressed: widget.showManualGpsButton ? _detectCurrentGps : null,
            onFullscreenTap:
                widget.showManualGpsButton ? _openFullscreenMap : null,
          ),

          const SizedBox(height: 12),

          // Address Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F7FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFD0E3F8)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFBFDBFE),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Alamat Pengerjaan',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (_isGeocoding)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF006699),
                        ),
                      )
                    else
                      const Icon(
                        Icons.verified_rounded,
                        size: 16,
                        color: Color(0xFF059669),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _isGeocoding
                      ? 'Mendeteksi alamat dari titik peta...'
                      : (_formatCleanAddress(state.addressDetail).isNotEmpty
                          ? _formatCleanAddress(state.addressDetail)
                          : 'Belum ada alamat tersimpan. Silakan atur di Pengaturan Profil.'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Koordinat: ${state.lokasiLat.toStringAsFixed(5)}, ${state.lokasiLng.toStringAsFixed(5)}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
                if (widget.showManualGpsButton) ...[
                  const SizedBox(height: 10),
                  AnimatedTapFeedback(
                    scaleFactor: 0.96,
                    onTap: _isLoadingGps ? null : _detectCurrentGps,
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_isLoadingGps)
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF006699),
                              ),
                            )
                          else
                            const Icon(
                              Icons.my_location_rounded,
                              size: 16,
                              color: Color(0xFF006699),
                            ),
                          const SizedBox(width: 6),
                          const Flexible(
                            child: Text(
                              'Gunakan Lokasi GPS Saat Ini',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF006699),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: Color(0xFF006699),
                size: 20,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Metode Pembayaran',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textHeadline,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildPaymentOption(
            method: PaymentMethod.qris,
            icon: Icons.qr_code_2_rounded,
            title: 'QRIS (Bebas Biaya Admin)',
            subtitle: 'Scan via GoPay, OVO, Dana, BCA & bank lainnya saat selesai',
          ),
          const SizedBox(height: 10),
          _buildPaymentOption(
            method: PaymentMethod.tunai,
            icon: Icons.payments_outlined,
            title: 'Tunai (Cash)',
            subtitle: 'Bayar langsung kepada teknisi setelah pengerjaan selesai',
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOption({
    required PaymentMethod method,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final isSelected = state.paymentMethod == method;
    return AnimatedTapFeedback(
      scaleFactor: 0.98,
      onTap: () {
        setState(() => state.paymentMethod = method);
        widget.onStateChanged();
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color:
                isSelected ? const Color(0xFF006699) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFDBEAFE)),
              ),
              child: Icon(icon, size: 22, color: const Color(0xFF006699)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_off_rounded,
              color: isSelected
                  ? const Color(0xFF006699)
                  : const Color(0xFF94A3B8),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceBreakdownCard() {
    final layananNama = state.selectedLayanan?.nama ?? 'Layanan Servis AC';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.receipt_outlined, color: Color(0xFF006699), size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Rincian Biaya Transparan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textHeadline,
                  ),
                ),
              ),
              Text(
                'Tarif Resmi',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildPriceRow(
            title: layananNama,
            amount: state.formattedBasePrice,
          ),
          const SizedBox(height: 8),
          _buildPriceRow(
            title: 'Biaya Tambahan',
            amount: 'Rp 0',
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: Color(0xFFE2E8F0)),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Biaya',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF006699),
                        ),
                      ),
                      Text(
                        'Sesuai Tarif Layanan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0A3B72),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      state.formattedTotal,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF006699),
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow({required String title, required String amount}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          amount,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }
}
