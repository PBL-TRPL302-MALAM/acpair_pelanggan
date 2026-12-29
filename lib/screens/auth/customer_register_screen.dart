import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_colors.dart';
import '../../utils/phone_number_formatter.dart';
import '../../widgets/whatsapp_input_field.dart';
import 'location_confirmation_screen.dart';

class CustomerRegisterScreen extends StatefulWidget {
  final String? initialPhone;

  const CustomerRegisterScreen({
    super.key,
    this.initialPhone,
  });

  @override
  State<CustomerRegisterScreen> createState() => _CustomerRegisterScreenState();
}

class _CustomerRegisterScreenState extends State<CustomerRegisterScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  final FocusNode _pinFocusNode = FocusNode();
  bool _isPinFocused = false;
  bool _obscurePin = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController(
      text: widget.initialPhone != null && widget.initialPhone!.isNotEmpty
          ? IndonesianPhoneNumberFormatter.format(widget.initialPhone!)
          : '',
    );
    _pinFocusNode.addListener(() {
      if (mounted) {
        setState(() => _isPinFocused = _pinFocusNode.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _pinController.dispose();
    _pinFocusNode.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _handleSubmit() {
    final name = _nameController.text.trim();
    final rawPhone = _phoneController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final pin = _pinController.text.trim();

    if (name.isEmpty) {
      _showError('Silakan masukkan nama lengkap.');
      return;
    }

    if (rawPhone.isEmpty) {
      _showError('Silakan masukkan nomor WhatsApp.');
      return;
    }

    // Bersihkan tanda '-' dan ambil digit murni
    final cleanDigits = IndonesianPhoneNumberFormatter.clean(rawPhone);
    if (cleanDigits.length < 9) {
      _showError('Nomor WhatsApp minimal 9 digit.');
      return;
    }

    if (email.isEmpty) {
      _showError('Silakan masukkan alamat email untuk verifikasi OTP.');
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      _showError('Format alamat email tidak valid.');
      return;
    }

    // Normalisasi format no_telepon menjadi 08... agar konsisten dengan database dan login
    final normalizedPhone =
        IndonesianPhoneNumberFormatter.toNormalized08(rawPhone);

    if (pin.length != 6 || !RegExp(r'^\d{6}$').hasMatch(pin)) {
      _showError('PIN harus terdiri dari 6 digit angka.');
      return;
    }

    // Lanjut ke Konfirmasi Titik Lokasi Rumah & Verifikasi OTP
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LocationConfirmationScreen(
          customerName: name,
          customerPhone: normalizedPhone,
          customerEmail: email,
          customerPin: pin,
        ),
      ),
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
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Top Back Button (minimalist)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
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
                  ),
                  const SizedBox(height: 4),

                  // Logo tanpa background, ukuran lebih besar (konsisten dengan Login)
                  SizedBox(
                    width: 84,
                    height: 84,
                    child: Image.asset(
                      'icon/logo-removebg-preview.png',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(
                        Icons.ac_unit_rounded,
                        size: 50,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Centered Headline & Subtitle (konsisten dengan Login)
                  const Text(
                    'Registrasi Pelanggan',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Lengkapi data diri Anda untuk membuat akun ACPair.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 26),

                  // Form Input 1: Nama Lengkap
                  Container(
                    height: 54,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE2E8F0),
                        width: 1.2,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.person_outline_rounded,
                          color: Color(0xFF0F172A),
                          size: 21,
                        ),
                        const SizedBox(width: 12),
                        Container(
                          height: 22,
                          width: 1.2,
                          color: const Color(0xFFE2E8F0),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _nameController,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                            cursorColor: AppColors.primary,
                            decoration: const InputDecoration(
                              hintText: 'Nama lengkap (cth. Budi Setiawan)',
                              hintStyle: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF94A3B8),
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding:
                                  EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Form Input 2: Nomor WhatsApp (seragam dengan halaman Login)
                  WhatsAppInputField(
                    controller: _phoneController,
                  ),
                  const SizedBox(height: 8),

                  // Info Note
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Digunakan untuk verifikasi OTP & laporan servis resmi.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Form Input 3: Email (Verifikasi OTP)
                  Container(
                    height: 54,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE2E8F0),
                        width: 1.2,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.email_outlined,
                          color: Color(0xFF0F172A),
                          size: 21,
                        ),
                        const SizedBox(width: 12),
                        Container(
                          height: 22,
                          width: 1.2,
                          color: const Color(0xFFE2E8F0),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            key: const ValueKey('register_email_field'),
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                            cursorColor: AppColors.primary,
                            decoration: const InputDecoration(
                              hintText: 'Email aktif (cth. budi@email.com)',
                              hintStyle: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF94A3B8),
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding:
                                  EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Kode OTP dikirim ke email ini. Login harian tetap memakai nomor telepon & PIN.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        height: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Form Input 4: PIN Keamanan (6 Digit)
                  Container(
                    height: 54,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _isPinFocused
                            ? AppColors.primary
                            : const Color(0xFFE2E8F0),
                        width: _isPinFocused ? 1.6 : 1.2,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          color: Color(0xFF0F172A),
                          size: 21,
                        ),
                        const SizedBox(width: 12),
                        Container(
                          height: 22,
                          width: 1.2,
                          color: const Color(0xFFE2E8F0),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _pinController,
                            focusNode: _pinFocusNode,
                            keyboardType: TextInputType.number,
                            obscureText: _obscurePin,
                            maxLength: 6,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                              letterSpacing: 3.5,
                            ),
                            cursorColor: AppColors.primary,
                            decoration: const InputDecoration(
                              hintText: 'Masukkan 6 digit PIN',
                              hintStyle: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF94A3B8),
                                letterSpacing: 0,
                              ),
                              counterText: '',
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding:
                                  EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            _obscurePin
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: const Color(0xFF94A3B8),
                            size: 20,
                          ),
                          onPressed: () {
                            setState(() => _obscurePin = !_obscurePin);
                          },
                          splashRadius: 20,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),

                  // Primary CTA Button (konsisten dengan Login)
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _handleSubmit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Daftar & Verifikasi Nomor WhatsApp',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Footer Link: Sudah memiliki akun ACPair? Masuk di sini
                  InkWell(
                    onTap: () {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 6,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: RichText(
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textMuted,
                            ),
                            children: [
                              TextSpan(text: 'Sudah memiliki akun ACPair? '),
                              TextSpan(
                                text: 'Masuk di sini',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                  decoration: TextDecoration.underline,
                                  decorationColor: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
