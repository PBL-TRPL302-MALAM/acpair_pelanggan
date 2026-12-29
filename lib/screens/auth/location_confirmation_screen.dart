import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../services/api_service.dart';
import '../../services/location_service.dart';
import '../../services/registration_draft_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/interactive_map_preview.dart';
import 'registration_otp_screen.dart';

class LocationConfirmationScreen extends StatefulWidget {
  final String customerName;
  final String customerPhone;
  final String customerPin;
  final String? customerEmail;

  const LocationConfirmationScreen({
    super.key,
    required this.customerName,
    required this.customerPhone,
    required this.customerPin,
    this.customerEmail,
  });

  @override
  State<LocationConfirmationScreen> createState() =>
      _LocationConfirmationScreenState();
}

class _LocationConfirmationScreenState
    extends State<LocationConfirmationScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _notesController = TextEditingController();

  LatLng _selectedLocation = LocationService.defaultBatamCenter;
  String _detectedAddress = 'Mendeteksi alamat dari koordinat...';
  bool _isResolvingAddress = false;
  bool _isLocatingGps = false;
  bool _isGpsLocked = false;
  String _selectedUnits = '2 - 3 Unit';
  bool _isConfirmed = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _resolveAddressForLocation(_selectedLocation);
  }

  @override
  void dispose() {
    _mapController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _formatDisplayPhone(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) return '-';
    if (cleaned.startsWith('+62')) return cleaned;
    if (cleaned.startsWith('62')) return '+62 ${cleaned.substring(2)}';
    if (cleaned.startsWith('0')) return '+62 ${cleaned.substring(1)}';
    return '+62 $cleaned';
  }

  String _composeFullAddress() {
    final baseAddress = _detectedAddress.trim();
    final note = _notesController.text.trim();
    if (note.isEmpty) return baseAddress;
    if (baseAddress.isEmpty) return note;
    return '$baseAddress (Patokan: $note)';
  }

  Future<void> _resolveAddressForLocation(LatLng point) async {
    if (mounted) {
      setState(() => _isResolvingAddress = true);
    }

    final address = await LocationService.getAddressFromCoordinates(
      point.latitude,
      point.longitude,
    );

    if (!mounted) return;
    setState(() {
      _detectedAddress = address;
      _isResolvingAddress = false;
    });
  }

  Future<void> _onMapLocationChanged(LatLng point) async {
    setState(() {
      _selectedLocation = point;
      _isGpsLocked = false;
    });
    await _resolveAddressForLocation(point);
  }

  Future<void> _detectCurrentLocation() async {
    if (_isLocatingGps) return;
    setState(() => _isLocatingGps = true);

    try {
      final position = await LocationService.getCurrentPosition();
      final target = LatLng(position.latitude, position.longitude);
      if (!mounted) return;

      setState(() {
        _selectedLocation = target;
        _isGpsLocked = true;
      });
      await _resolveAddressForLocation(target);
    } catch (e) {
      if (!mounted) return;
      final message = e is LocationServiceException
          ? e.message
          : 'Gagal mengambil lokasi GPS perangkat. Pastikan GPS aktif.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLocatingGps = false);
      }
    }
  }

  Future<void> _openFullscreenPicker() async {
    final picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => FullscreenMapPickerScreen(
          initialLocation: _selectedLocation,
          pinLabel: 'Titik Lokasi Rumah',
        ),
      ),
    );
    if (picked != null && mounted) {
      await _onMapLocationChanged(picked);
    }
  }

  Future<void> _handleSaveAndProceed() async {
    if (_isLoading) return;

    if (!_isConfirmed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Silakan centang persetujuan titik koordinat dan alamat rumah.',
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final alamatDetail = _composeFullAddress();
    final lokasiLat = _selectedLocation.latitude;
    final lokasiLng = _selectedLocation.longitude;

    // Simpan koordinat & alamat terpilih ke SharedPreferences agar otomatis terbaca di Pemesanan
    await LocationService.saveLocation(
      lat: lokasiLat,
      lng: lokasiLng,
      alamat: alamatDetail,
    );

    if (!mounted) return;

    // Langkah 3: Simpan draft registrasi & kirim OTP awal via POST /api/auth/otp/send,
    // lalu buka halaman/route verifikasi OTP terpisah (aman saat user pindah ke app email/WA).
    setState(() => _isLoading = true);

    var draft = RegistrationDraft(
      nama: widget.customerName,
      noTelepon: widget.customerPhone,
      email: widget.customerEmail,
      pin: widget.customerPin,
      alamatDetail: alamatDetail,
      lokasiLat: lokasiLat,
      lokasiLng: lokasiLng,
    );
    await RegistrationDraftService.saveDraft(draft);

    final otpRes = await ApiService.sendOtp(
      noTelepon: widget.customerPhone,
      email: widget.customerEmail,
      purpose: 'register',
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    final int? ttlSeconds =
        (otpRes['cooldown_seconds'] ?? otpRes['ttl_seconds']) as int?;
    if (ttlSeconds != null && ttlSeconds > 0) {
      draft = draft.copyWith(
        otpExpiresAtEpochMs:
            RegistrationDraftService.computeExpiryEpochMsFromTtl(ttlSeconds),
      );
      await RegistrationDraftService.saveDraft(draft);
    }

    if (!mounted) return;

    if (otpRes['success'] != true) {
      final msg = (otpRes['message'] ?? 'Gagal mengirim kode OTP.').toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: RegistrationOtpScreen.routeName),
        builder: (_) => RegistrationOtpScreen(draft: draft),
      ),
    );
  }

  void _showUnitPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih Estimasi Volume Unit AC',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textHeadline,
                  ),
                ),
                const SizedBox(height: 16),
                ...['1 Unit', '2 - 3 Unit', '4 - 6 Unit', '> 6 Unit'].map((unit) {
                  return ListTile(
                    title: Text(
                      unit,
                      style: TextStyle(
                        fontWeight: _selectedUnits == unit
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: _selectedUnits == unit
                            ? AppColors.primaryBlue
                            : AppColors.textHeadline,
                      ),
                    ),
                    trailing: _selectedUnits == unit
                        ? const Icon(Icons.check, color: AppColors.primaryBlue)
                        : null,
                    onTap: () {
                      setState(() => _selectedUnits = unit);
                      Navigator.of(ctx).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Navigation Bar (konsisten dengan Registrasi Step 1)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(50),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: const Icon(
                            Icons.arrow_back_rounded,
                            color: Color(0xFF0F172A),
                            size: 20,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: Image.asset(
                          'icon/logo-removebg-preview.png',
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                            Icons.ac_unit_rounded,
                            size: 28,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 40, height: 40),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Sub-header step badge
                  const Text(
                    'LANGKAH 2 DARI 3 • VERIFIKASI LOKASI',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Title: Konfirmasi Titik Lokasi Rumah
                  const Text(
                    'Konfirmasi Titik Lokasi Rumah',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.4,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Card 1: Interactive OpenStreetMap Preview (Titik Awal Batam)
                  InteractiveMapPreview(
                    initialLocation: LocationService.defaultBatamCenter,
                    selectedLocation: _selectedLocation,
                    mapController: _mapController,
                    height: 240,
                    showGpsButton: true,
                    isLoadingGps: _isLocatingGps,
                    pinLabel: 'Titik Lokasi Rumah',
                    onLocationChanged: _onMapLocationChanged,
                    onGpsPressed: _detectCurrentLocation,
                    onFullscreenTap: _openFullscreenPicker,
                  ),
                  const SizedBox(height: 16),

                  // Alamat GPS Otomatis (flat border konsisten)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE2E8F0),
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Row Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(
                                    Icons.location_on_outlined,
                                    size: 18,
                                    color: Color(0xFF0284C7),
                                  ),
                                  SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'ALAMAT GPS OTOMATIS',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF64748B),
                                        letterSpacing: 0.6,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Real Street Address Text from Geocoding
                        if (_isResolvingAddress)
                          Row(
                            children: const [
                              SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF0284C7),
                                ),
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Mengambil alamat jalan dari koordinat...',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ],
                          )
                        else
                          Text(
                            _detectedAddress,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                              height: 1.35,
                            ),
                          ),
                        const SizedBox(height: 6),
                        Text(
                          'Koordinat: ${_selectedLocation.latitude.toStringAsFixed(5)}, ${_selectedLocation.longitude.toStringAsFixed(5)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Notes Field
                        const Text(
                          'Catatan Patokan Khusus (opsional)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 6),

                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                              width: 1.2,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.fence_rounded,
                                size: 18,
                                color: Color(0xFF64748B),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _notesController,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1E293B),
                                  ),
                                  decoration: const InputDecoration(
                                    hintText:
                                        'cth. Rumah pagar hitam samping masjid',
                                    hintStyle: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Ringkasan Pendaftaran (flat border konsisten)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE2E8F0),
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'RINGKASAN PENDAFTARAN',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF64748B),
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Two info columns
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Nama Lengkap',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      widget.customerName.trim().isNotEmpty
                                          ? widget.customerName.trim()
                                          : '-',
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0F172A),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'No. WhatsApp',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _formatDisplayPhone(widget.customerPhone),
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0F172A),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Estimasi Volume Unit AC
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Flexible(
                              child: Text(
                                'Estimasi Volume Unit AC:',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: _showUnitPicker,
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE0EDFD),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: const Color(0xFFBEDBFE),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.ac_unit_rounded,
                                      size: 15,
                                      color: Color(0xFF0077C8),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _selectedUnits,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0077C8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Checkbox Confirmation
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: _isConfirmed,
                          activeColor: const Color(0xFF0077C8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          onChanged: (val) {
                            setState(() => _isConfirmed = val ?? false);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Titik koordinat dan detail alamat rumah sudah tepat untuk penugasan tim servis teknisi.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF475569),
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Primary Button (CTA - konsisten dengan Login & Register Step 1)
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleSaveAndProceed,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            AppColors.primary.withValues(alpha: 0.7),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Text(
                                    'Simpan Alamat & Lanjut Verifikasi OTP',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(Icons.arrow_forward_rounded, size: 19),
                                ],
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Bottom Action Link: Pilih Titik Manual di Peta (Layar Penuh)
                  Center(
                    child: InkWell(
                      onTap: _openFullscreenPicker,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(
                              Icons.place_outlined,
                              size: 16,
                              color: Color(0xFF475569),
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Pilih Titik Manual di Peta',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
