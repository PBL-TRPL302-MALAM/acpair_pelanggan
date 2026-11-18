import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../services/api_service.dart';
import '../../services/location_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/interactive_map_preview.dart';
import '../../widgets/otp_modal_sheet.dart';
import '../login_screen.dart';

class LocationConfirmationScreen extends StatefulWidget {
  final String customerName;
  final String customerPhone;
  final String customerPin;

  const LocationConfirmationScreen({
    super.key,
    required this.customerName,
    required this.customerPhone,
    required this.customerPin,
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

    // Langkah 3: Buka Modal OTP (kode 123456 valid tanpa Firebase)
    // Teruskan alamat_detail, lokasi_lat, lokasi_lng bersama nama, no_telepon, dan pin ke POST /auth/register/pelanggan
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => OtpModalSheet(
        phoneNumber: widget.customerPhone,
        submitButtonText: 'Verifikasi & Daftar',
        alamatDetail: alamatDetail,
        lokasiLat: lokasiLat,
        lokasiLng: lokasiLng,
        onOtpVerified: (_) async {
          if (mounted) setState(() => _isLoading = true);
          final result = await ApiService.registerPelanggan(
            nama: widget.customerName,
            noTelepon: widget.customerPhone,
            pin: widget.customerPin,
            alamatDetail: alamatDetail,
            lokasiLat: lokasiLat,
            lokasiLng: lokasiLng,
          );
          if (mounted) setState(() => _isLoading = false);

          if (ctx.mounted) {
            Navigator.of(ctx).pop();
          }
          if (!mounted) return;

          final message = (result['message'] ?? '').toString();
          if (result['success'] == true) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  message.isNotEmpty
                      ? message
                      : 'Pendaftaran berhasil! Silakan masuk dengan akun Anda.',
                ),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
              ),
            );
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  message.isNotEmpty
                      ? message
                      : 'Registrasi gagal. Silakan coba lagi.',
                ),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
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
        return Container(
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
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),

                  // Top Navigation Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Back Button
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(50),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0A000000),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: Color(0xFF1E293B),
                            size: 20,
                          ),
                        ),
                      ),

                      // Logo + Brand Name
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            padding: const EdgeInsets.all(2),
                            child: Image.asset(
                              'icon/logo-removebg-preview.png',
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(
                                Icons.ac_unit,
                                size: 20,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'ACPair',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.brandTitle,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              Text(
                                'DIGITAL AC SOLUTIONS',
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textSubtitle,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // GPS Crosshair Button (Pojok Kanan Atas)
                      InkWell(
                        onTap: _isLocatingGps ? null : _detectCurrentLocation,
                        borderRadius: BorderRadius.circular(50),
                        child: Tooltip(
                          message: 'Deteksi Lokasi GPS Saat Ini',
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2FE),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFBAE6FD),
                              ),
                            ),
                            child: Center(
                              child: _isLocatingGps
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          Color(0xFF0284C7),
                                        ),
                                      ),
                                    )
                                  : const Icon(
                                      Icons.gps_fixed_rounded,
                                      color: Color(0xFF0284C7),
                                      size: 20,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Sub-header step badge
                  Row(
                    children: const [
                      Icon(
                        Icons.verified_outlined,
                        size: 15,
                        color: Color(0xFF0077C8),
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'LANGKAH 2 DARI 3: VERIFIKASI LOKASI',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0077C8),
                            letterSpacing: 0.7,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Title: Konfirmasi Titik Lokasi Rumah
                  const Text(
                    'Konfirmasi Titik Lokasi\nRumah',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textHeadline,
                      letterSpacing: -0.5,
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

                  // Card 2: Alamat GPS Otomatis
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x06000000),
                          blurRadius: 12,
                          offset: Offset(0, 3),
                        ),
                      ],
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
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _isLocatingGps || _isResolvingAddress
                                    ? const Color(0xFFE0F2FE)
                                    : const Color(0xFF6EE7B7),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _isLocatingGps || _isResolvingAddress
                                        ? Icons.sync_rounded
                                        : Icons.check_circle,
                                    size: 12,
                                    color: _isLocatingGps || _isResolvingAddress
                                        ? const Color(0xFF0369A1)
                                        : const Color(0xFF065F46),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _isLocatingGps
                                        ? 'Mencari GPS...'
                                        : _isResolvingAddress
                                            ? 'Memuat Alamat...'
                                            : _isGpsLocked
                                                ? 'Sinyal GPS Aktif'
                                                : 'Titik Peta Terpilih',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: _isLocatingGps ||
                                              _isResolvingAddress
                                          ? const Color(0xFF0369A1)
                                          : const Color(0xFF065F46),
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
                            color: const Color(0xFFF1F5FB),
                            borderRadius: BorderRadius.circular(14),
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

                  // Card 3: Ringkasan Pendaftaran (Nama & Telepon Asli dari Langkah 1)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x06000000),
                          blurRadius: 12,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Flexible(
                              child: Text(
                                'RINGKASAN PENDAFTARAN',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF64748B),
                                  letterSpacing: 0.6,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(
                                  Icons.lock_outline_rounded,
                                  size: 13,
                                  color: Color(0xFF0284C7),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Data Tersimpan',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0284C7),
                                  ),
                                ),
                              ],
                            ),
                          ],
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
                  const SizedBox(height: 16),

                  // Card 4: Info Highlight "Presisi & Bebas Repot"
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFDBEAFE)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: Color(0xFF0284C7),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.bolt_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Presisi & Bebas Repot',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Deteksi koordinat GPS presisi memastikan teknisi terdekat ACPair dapat langsung meluncur ke rumah tanpa tersesat dan tanpa repot kirim share-loc ulang.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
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

                  // Primary Button (CTA)
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleSaveAndProceed,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF005D9E),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            const Color(0xFF005D9E).withValues(alpha: 0.7),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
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
