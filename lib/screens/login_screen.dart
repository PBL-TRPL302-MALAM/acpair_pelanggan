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
      backgroundColor: AppColors.pageBackground,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.pageBackgroundGradientStart,
              AppColors.pageBackgroundGradientEnd,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 14),

                    // Logo Container (Squircle with soft shadow & border)
                    Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFFE2E8F0),
                          width: 1.2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x100077C8),
                            blurRadius: 14,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(10),
                      child: Image.asset(
                        'icon/logo-removebg-preview.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.ac_unit_rounded,
                            size: 32,
                            color: AppColors.primaryBlue,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Brand Title: ACPair
                    const Text(
                      'ACPair',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.brandTitle,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 2),

                    // Tagline: DIGITAL AC SOLUTIONS
                    const Text(
                      'DIGITAL AC SOLUTIONS',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSubtitle,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Trust Badge (Pill)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.badgeBackground,
                        borderRadius: BorderRadius.circular(50),
                        border: Border.all(
                          color: const Color(0xFFBEDBFE),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.verified,
                            color: AppColors.badgeIcon,
                            size: 15,
                          ),
                          SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'Layanan Servis AC Presisi & Bergaransi 30 Hari',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.badgeText,
                                letterSpacing: 0.1,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Main White Card
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.cardWhite,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: const Color(0xFFE2E8F0),
                          width: 1.2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0A0F172A),
                            blurRadius: 20,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 18,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Card Title
                          const Text(
                            'Masuk ke Akun Anda',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textHeadline,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 4),

                          // Card Subtitle
                          const Text(
                            'Masukkan nomor WhatsApp terdaftar dan 6 digit PIN keamanan akun Anda.',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              color: AppColors.textSubtitle,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Field Label: Nomor WhatsApp
                          const Text(
                            'Nomor WhatsApp',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textHeadline,
                            ),
                          ),
                          const SizedBox(height: 6),

                          // WhatsApp Input Box
                          WhatsAppInputField(
                            controller: _phoneController,
                          ),
                          const SizedBox(height: 12),

                          // Field Label: PIN Keamanan (6 Digit)
                          const Text(
                            'PIN Keamanan (6 Digit)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textHeadline,
                            ),
                          ),
                          const SizedBox(height: 6),

                          // PIN Input Box matching WhatsAppInputField aesthetic
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.inputBackground,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _isPinFocused
                                    ? AppColors.primaryBlue
                                    : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.lock_outline_rounded,
                                  color: Color(0xFF0F172A),
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  height: 24,
                                  width: 1.5,
                                  color: const Color(0xFFCBD5E1),
                                ),
                                const SizedBox(width: 10),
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
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1E293B),
                                      letterSpacing: 4.0,
                                    ),
                                    cursorColor: AppColors.primaryBlue,
                                    decoration: const InputDecoration(
                                      hintText: '••••••',
                                      hintStyle: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF94A3B8),
                                        letterSpacing: 4.0,
                                      ),
                                      counterText: '',
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding:
                                          EdgeInsets.symmetric(vertical: 12),
                                    ),
                                    onSubmitted: (_) => _handleLogin(),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    _obscurePin
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: const Color(0xFF64748B),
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
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryBlue,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),

                          // Hint Text with Green Icon
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.verified_user_outlined,
                                  size: 14,
                                  color: AppColors.textHintGreen,
                                ),
                              ),
                              SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Akses akun pelanggan aman dengan nomor WhatsApp & PIN 6-digit.',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSubtitle,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          // Primary Action Button (CTA)
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _handleLogin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryBlue,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: AppColors.primaryBlue
                                    .withValues(alpha: 0.7),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          Colors.white,
                                        ),
                                      ),
                                    )
                                  : FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: const [
                                          Text(
                                            'Masuk ke Akun',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.2,
                                            ),
                                          ),
                                          SizedBox(width: 8),
                                          Icon(
                                            Icons.arrow_forward_rounded,
                                            size: 18,
                                          ),
                                        ],
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Switcher to Register
                          Center(
                            child: InkWell(
                              onTap: _isLoading
                                  ? null
                                  : () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              CustomerRegisterScreen(
                                            initialPhone:
                                                _phoneController.text.trim(),
                                          ),
                                        ),
                                      );
                                    },
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                  horizontal: 4,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: RichText(
                                    text: const TextSpan(
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSubtitle,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: 'Belum memiliki akun ACPair? ',
                                        ),
                                        TextSpan(
                                          text: 'Daftar Sekarang',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primaryBlue,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
