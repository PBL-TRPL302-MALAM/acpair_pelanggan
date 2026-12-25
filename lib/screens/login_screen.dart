import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../utils/phone_number_formatter.dart';
import '../widgets/whatsapp_input_field.dart';
import 'auth/customer_register_screen.dart';
import 'auth/forgot_pin_screen.dart';
import 'main_navigation_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _phoneController;
  final TextEditingController _pinController = TextEditingController();
  final FocusNode _pinFocusNode = FocusNode();
  bool _isPinFocused = false;
  bool _obscurePin = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController();
    _pinFocusNode.addListener(() {
      if (mounted) {
        setState(() => _isPinFocused = _pinFocusNode.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _pinController.dispose();
    _pinFocusNode.dispose();
    super.dispose();
  }

  void _showErrorSnackBar(String message, {SnackBarAction? action}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: action != null ? 5 : 3),
        action: action,
      ),
    );
  }

  Future<void> _handleLogin() async {
    if (_isLoading) return;

    final rawPhone = _phoneController.text.trim();
    final pin = _pinController.text.trim();

    if (rawPhone.isEmpty) {
      _showErrorSnackBar('Silakan masukkan nomor WhatsApp Anda.');
      return;
    }

    final phone = IndonesianPhoneNumberFormatter.toNormalized08(rawPhone);

    if (pin.length != 6 || !RegExp(r'^\d{6}$').hasMatch(pin)) {
      _showErrorSnackBar('Silakan masukkan 6 digit PIN keamanan Anda.');
      return;
    }

    setState(() => _isLoading = true);

    final result = await ApiService.login(
      noTelepon: phone,
      pin: pin,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const MainNavigationShell(),
        ),
      );
    } else {
      final errorCode = (result['code'] ?? '').toString().trim();
      final statusCode = result['statusCode'];
      final errorMessage = (result['message'] ?? '').toString().trim();
      final isNotRegistered =
          errorCode == 'NOT_REGISTERED' ||
          (statusCode == 404 && errorCode.isEmpty);

      _showErrorSnackBar(
        errorMessage.isNotEmpty
            ? errorMessage
            : 'Login gagal. Periksa nomor WhatsApp dan PIN Anda.',
        action: isNotRegistered
            ? SnackBarAction(
                label: 'Daftar',
                textColor: Colors.white,
                onPressed: () {
                  if (!mounted) return;
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CustomerRegisterScreen(
                        initialPhone: phone,
                      ),
                    ),
                  );
                },
              )
            : null,
      );
    }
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
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 12),

                  // Logo tanpa background, ukuran lebih besar
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: Image.asset(
                      'icon/logo-removebg-preview.png',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.ac_unit_rounded,
                          size: 56,
                          color: AppColors.primary,
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Centered Headline (tipografi desain sebelumnya, tanpa ikon di sampingnya)
                  const Text(
                    'Masuk ke Akun Anda',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Centered Subtitle
                  const Text(
                    'Masukkan nomor WhatsApp dan PIN 6 digit Anda.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 30),

                  // WhatsApp Input Field (langsung di canvas tanpa card)
                  WhatsAppInputField(
                    controller: _phoneController,
                  ),
                  const SizedBox(height: 14),

                  // PIN Input Field (seragam dengan reference photo)
                  Container(
                    height: 54,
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
                            enabled: !_isLoading,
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
                            onSubmitted: (_) => _handleLogin(),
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
                  const SizedBox(height: 10),

                  // Lupa PIN? di kanan (Remember me dihapus)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _isLoading
                          ? null
                          : () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  settings: const RouteSettings(
                                    name: ForgotPinScreen.routeName,
                                  ),
                                  builder: (_) => ForgotPinScreen(
                                    initialPhone:
                                        _phoneController.text.trim(),
                                  ),
                                ),
                              );
                            },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Lupa PIN?',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Primary Action Button (Solid #0073B7, tanpa gradient)
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            AppColors.primary.withValues(alpha: 0.7),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text(
                              'Masuk ke Akun',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Footer Switcher to Register
                  InkWell(
                    onTap: _isLoading
                        ? null
                        : () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => CustomerRegisterScreen(
                                  initialPhone: _phoneController.text.trim(),
                                ),
                              ),
                            );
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
                              TextSpan(
                                text: 'Belum memiliki akun ACPair? ',
                              ),
                              TextSpan(
                                text: 'Daftar Sekarang',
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
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
