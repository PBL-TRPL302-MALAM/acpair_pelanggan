import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../services/api_service.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/app_modal_sheet.dart';

class ChangePinSheet extends StatefulWidget {
  final String userId;
  final Future<void> Function(String successMessage) onPinChanged;

  const ChangePinSheet({
    super.key,
    required this.userId,
    required this.onPinChanged,
  });

  @override
  State<ChangePinSheet> createState() => _ChangePinSheetState();
}

class _ChangePinSheetState extends State<ChangePinSheet> {
  final _currentPinCtrl = TextEditingController();
  final _newPinCtrl = TextEditingController();
  final _confirmPinCtrl = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _currentPinCtrl.dispose();
    _newPinCtrl.dispose();
    _confirmPinCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_isSaving) return;

    final currentPin = _currentPinCtrl.text.trim();
    final newPin = _newPinCtrl.text.trim();
    final confirmPin = _confirmPinCtrl.text.trim();
    final pinPattern = RegExp(r'^\d{6}$');

    if (!pinPattern.hasMatch(currentPin)) {
      setState(() => _errorMessage = 'PIN saat ini wajib terdiri dari 6 digit angka.');
      return;
    }
    if (!pinPattern.hasMatch(newPin)) {
      setState(() => _errorMessage = 'PIN baru wajib terdiri dari 6 digit angka.');
      return;
    }
    if (newPin == currentPin) {
      setState(
        () => _errorMessage = 'PIN baru tidak boleh sama dengan PIN saat ini.',
      );
      return;
    }
    if (confirmPin != newPin) {
      setState(
        () => _errorMessage = 'Konfirmasi PIN baru tidak cocok.',
      );
      return;
    }

    final resolvedId = widget.userId.isNotEmpty
        ? widget.userId
        : (await ApiService.getUserId() ?? '');

    if (resolvedId.isEmpty) {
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

    final result = await ApiService.ubahPinPelanggan(
      id: resolvedId,
      pinLama: currentPin,
      pinBaru: newPin,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    final message = (result['message'] ?? '').toString().trim();
    if (result['success'] == true) {
      Navigator.of(context).pop();
      await widget.onPinChanged(
        message.isNotEmpty ? message : 'PIN keamanan berhasil diperbarui!',
      );
    } else {
      setState(() {
        _errorMessage = message.isNotEmpty
            ? message
            : 'Gagal mengubah PIN. Silakan periksa kembali PIN Anda.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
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
              title: 'Ubah PIN Keamanan',
              subtitle: 'Masukkan PIN 6 digit saat ini dan PIN baru Anda',
              icon: Icons.lock_reset_rounded,
              iconColor: Color(0xFF005D9E),
              iconBgColor: Color(0xFFEFF6FF),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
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
                    _buildPinField(
                      controller: _currentPinCtrl,
                      label: 'PIN Saat Ini (6 Digit)',
                      obscure: _obscureCurrent,
                      onToggleObscure: () =>
                          setState(() => _obscureCurrent = !_obscureCurrent),
                    ),
                    const SizedBox(height: 12),
                    _buildPinField(
                      controller: _newPinCtrl,
                      label: 'PIN Baru (6 Digit)',
                      obscure: _obscureNew,
                      onToggleObscure: () =>
                          setState(() => _obscureNew = !_obscureNew),
                    ),
                    const SizedBox(height: 12),
                    _buildPinField(
                      controller: _confirmPinCtrl,
                      label: 'Konfirmasi PIN Baru (6 Digit)',
                      obscure: _obscureConfirm,
                      onToggleObscure: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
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
                onPressed: _isSaving ? null : _handleSubmit,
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
                        'Simpan PIN Baru',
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

  Widget _buildPinField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onToggleObscure,
  }) {
    return TextField(
      controller: controller,
      enabled: !_isSaving,
      obscureText: obscure,
      keyboardType: TextInputType.number,
      maxLength: 6,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        prefixIcon: const Icon(
          Icons.pin_outlined,
          size: 20,
          color: Color(0xFF005D9E),
        ),
        suffixIcon: IconButton(
          onPressed: onToggleObscure,
          icon: Icon(
            obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: 20,
            color: const Color(0xFF64748B),
          ),
        ),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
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
      ),
    );
  }
}
