import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../../../models/user_profile_model.dart';
import '../../../services/api_service.dart';
import '../../../services/location_service.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/app_modal_sheet.dart';
import '../../../widgets/interactive_map_preview.dart';

class EditProfileSheet extends StatefulWidget {
  final UserProfileModel profile;
  final double? currentLat;
  final double? currentLng;
  final Future<void> Function(String successMessage) onProfileUpdated;

  const EditProfileSheet({
    super.key,
    required this.profile,
    this.currentLat,
    this.currentLng,
    required this.onProfileUpdated,
  });

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late LatLng _selectedPoint;

  bool _isResolvingAddress = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.profile.name);
    _phoneCtrl = TextEditingController(text: widget.profile.phoneNumber);
    _addressCtrl = TextEditingController(text: widget.profile.alamatDetail);
    _selectedPoint = LatLng(
      widget.currentLat ??
          widget.profile.lokasiLat ??
          LocationService.defaultBatamLat,
      widget.currentLng ??
          widget.profile.lokasiLng ??
          LocationService.defaultBatamLng,
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLocationOnMap() async {
    if (_isSaving) return;
    final picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => FullscreenMapPickerScreen(
          initialLocation: _selectedPoint,
          pinLabel: 'Titik Lokasi Profil',
        ),
      ),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _selectedPoint = picked;
      _isResolvingAddress = true;
      _errorMessage = null;
    });

    final resolved = await LocationService.getAddressFromCoordinates(
      picked.latitude,
      picked.longitude,
    );
    if (!mounted) return;
    setState(() {
      if (resolved.trim().isNotEmpty) {
        _addressCtrl.text = resolved.trim();
      }
      _isResolvingAddress = false;
    });
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;

    final newName = _nameCtrl.text.trim();
    final newPhone = _phoneCtrl.text.trim();
    final newAddress = _addressCtrl.text.trim();
    final digitsOnlyPhone = newPhone.replaceAll(RegExp(r'\D'), '');

    if (newName.isEmpty) {
      setState(() => _errorMessage = 'Nama lengkap tidak boleh kosong.');
      return;
    }
    if (digitsOnlyPhone.length < 9) {
      setState(
        () => _errorMessage =
            'Nomor WhatsApp tidak valid (minimal 9 digit angka).',
      );
      return;
    }
    if (newAddress.isEmpty) {
      setState(() => _errorMessage = 'Alamat utama tidak boleh kosong.');
      return;
    }

    final userId = widget.profile.id.isNotEmpty
        ? widget.profile.id
        : (await ApiService.getUserId() ?? '');

    if (userId.isEmpty) {
      setState(
        () => _errorMessage =
            'Sesi pengguna tidak ditemukan. Silakan masuk kembali.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final result = await ApiService.updatePelangganProfil(
      id: userId,
      nama: newName,
      noTelepon: newPhone,
      alamatDetail: newAddress,
      lokasiLat: _selectedPoint.latitude,
      lokasiLng: _selectedPoint.longitude,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    final message = (result['message'] ?? '').toString().trim();
    if (result['success'] == true) {
      Navigator.of(context).pop();
      await widget.onProfileUpdated(
        message.isNotEmpty ? message : 'Profil berhasil diperbarui!',
      );
    } else {
      setState(() {
        _errorMessage = message.isNotEmpty
            ? message
            : 'Gagal memperbarui profil. Silakan coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppModalHeader(
              title: 'Edit Profil',
              subtitle: 'Perbarui nama, nomor WhatsApp & alamat utama',
              icon: Icons.manage_accounts_rounded,
              iconColor: Color(0xFF005D9E),
              iconBgColor: Color(0xFFEFF6FF),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_errorMessage != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 18,
                              color: AppColors.error,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFB91C1C),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    TextField(
                      controller: _nameCtrl,
                      enabled: !_isSaving,
                      textCapitalization: TextCapitalization.words,
                      decoration: _inputDecoration(
                        label: 'Nama Lengkap',
                        icon: Icons.person_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _phoneCtrl,
                      enabled: !_isSaving,
                      keyboardType: TextInputType.phone,
                      decoration: _inputDecoration(
                        label: 'Nomor WhatsApp',
                        icon: Icons.phone_outlined,
                        hint: 'Contoh: 0812xxxxxxxx',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _addressCtrl,
                      enabled: !_isSaving && !_isResolvingAddress,
                      maxLines: 2,
                      decoration: _inputDecoration(
                        label: 'Alamat Utama',
                        icon: Icons.location_on_outlined,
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
                            Icons.my_location_rounded,
                            size: 18,
                            color: Color(0xFF005D9E),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Titik Koordinat Lokasi',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _isResolvingAddress
                                      ? 'Memperbarui alamat dari peta...'
                                      : '${_selectedPoint.latitude.toStringAsFixed(5)}, ${_selectedPoint.longitude.toStringAsFixed(5)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _isSaving ? null : _pickLocationOnMap,
                            icon: const Icon(Icons.map_rounded, size: 16),
                            label: const Text(
                              'Pilih di Peta',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _handleSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF005D9E),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Simpan Perubahan',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20, color: const Color(0xFF005D9E)),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF005D9E), width: 1.5),
      ),
    );
  }
}
