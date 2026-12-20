import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_service.dart';
import '../../services/registration_draft_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/phone_number_formatter.dart';

enum _ForgotPinStep { enterEmail, verifyOtp, resetPin }

class ForgotPinScreen extends StatefulWidget {
  static const String routeName = '/forgot-pin';

  final String? initialPhone;

  const ForgotPinScreen({super.key, this.initialPhone});

  @override
  State<ForgotPinScreen> createState() => _ForgotPinScreenState();
}

class _ForgotPinScreenState extends State<ForgotPinScreen>
    with WidgetsBindingObserver {
  static const int _otpLength = 6;
  static const String _keyForgotPinDraft = 'forgot_pin_draft_v1';

  final TextEditingController _emailController = TextEditingController();
  late final TextEditingController _phoneController;
  final TextEditingController _newPinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();

  final List<TextEditingController> _otpControllers =
      List.generate(_otpLength, (_) => TextEditingController());
  final List<FocusNode> _otpFocusNodes =
      List.generate(_otpLength, (_) => FocusNode());

  _ForgotPinStep _step = _ForgotPinStep.enterEmail;
  int? _otpExpiresAtEpochMs;
  int? _otpLockedUntilEpochMs;
  int _remainingSeconds = 0;
  int _lockRemainingSeconds = 0;
  Timer? _countdownTimer;

  bool _isLoading = false;
  bool _obscureNewPin = true;
  bool _obscureConfirmPin = true;
  String? _errorMessage;
  String _verifiedOtp = '';
  String? _otpVerifiedToken;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _phoneController = TextEditingController(
      text: (widget.initialPhone ?? '').trim().isNotEmpty
          ? IndonesianPhoneNumberFormatter.format(widget.initialPhone!.trim())
          : '',
    );
    _restoreDraft();
  }

  Future<void> _restoreDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyForgotPinDraft);
      if (raw == null || raw.trim().isEmpty || !mounted) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final map = Map<String, dynamic>.from(decoded);

      final savedEmail = (map['email'] ?? '').toString().trim();
      final savedPhone = (map['no_telepon'] ?? '').toString().trim();
      final savedStepName = (map['step'] ?? '').toString();
      final savedExpiry = (map['otp_expires_at_epoch_ms'] as num?)?.toInt();
      final savedLock = (map['otp_locked_until_epoch_ms'] as num?)?.toInt();
      final savedOtp = (map['otp_input'] ?? '').toString();
      final savedVerifiedOtp = (map['verified_otp'] ?? '').toString();
      final savedToken = (map['otp_verified_token'] ?? '').toString().trim();

      if (savedEmail.isNotEmpty) _emailController.text = savedEmail;
      if (savedPhone.isNotEmpty && _phoneController.text.trim().isEmpty) {
        _phoneController.text = IndonesianPhoneNumberFormatter.format(savedPhone);
      }
      final digits = savedOtp.replaceAll(RegExp(r'\D'), '');
      for (int i = 0; i < _otpLength && i < digits.length; i++) {
        _otpControllers[i].text = digits[i];
      }

      _ForgotPinStep restoredStep = _ForgotPinStep.enterEmail;
      if (savedStepName == _ForgotPinStep.resetPin.name &&
          savedToken.isNotEmpty &&
          savedVerifiedOtp.length == _otpLength) {
        restoredStep = _ForgotPinStep.resetPin;
      } else if (savedStepName == _ForgotPinStep.verifyOtp.name ||
          savedExpiry != null) {
        restoredStep = _ForgotPinStep.verifyOtp;
      }

      setState(() {
        _step = restoredStep;
        _otpExpiresAtEpochMs = savedExpiry;
        _otpLockedUntilEpochMs = savedLock;
        _verifiedOtp = savedVerifiedOtp;
        _otpVerifiedToken = savedToken.isNotEmpty ? savedToken : null;
      });
      _syncRemainingFromExpiry();
    } catch (_) {}
  }

  Future<void> _saveDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _keyForgotPinDraft,
        jsonEncode({
          'email': _normalizedEmail,
          'no_telepon': _normalizedPhone,
          'step': _step.name,
          if (_otpExpiresAtEpochMs != null)
            'otp_expires_at_epoch_ms': _otpExpiresAtEpochMs,
          if (_otpLockedUntilEpochMs != null)
            'otp_locked_until_epoch_ms': _otpLockedUntilEpochMs,
          'otp_input': _otpCode,
          if (_verifiedOtp.isNotEmpty) 'verified_otp': _verifiedOtp,
          if (_otpVerifiedToken != null && _otpVerifiedToken!.isNotEmpty)
            'otp_verified_token': _otpVerifiedToken,
        }),
      );
    } catch (_) {}
  }

  Future<void> _clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyForgotPinDraft);
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _emailController.dispose();
    _phoneController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _saveDraft();
    } else if (state == AppLifecycleState.resumed &&
        _step == _ForgotPinStep.verifyOtp) {
      _syncRemainingFromExpiry();
    }
  }

  int _computeRemainingSeconds(int? epochMs) {
    if (epochMs == null) return 0;
    final diffMs = epochMs - DateTime.now().millisecondsSinceEpoch;
    if (diffMs <= 0) return 0;
    return (diffMs / 1000).ceil();
  }

  void _syncRemainingFromExpiry() {
    final remaining = _computeRemainingSeconds(_otpExpiresAtEpochMs);
    final lockRemaining = _computeRemainingSeconds(_otpLockedUntilEpochMs);
    if (mounted) {
      setState(() {
        _remainingSeconds = remaining;
        _lockRemainingSeconds = lockRemaining;
      });
    }

    _countdownTimer?.cancel();
    if (remaining > 0 || lockRemaining > 0) {
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        final next = _computeRemainingSeconds(_otpExpiresAtEpochMs);
        final nextLock = _computeRemainingSeconds(_otpLockedUntilEpochMs);
        setState(() {
          _remainingSeconds = next;
          _lockRemainingSeconds = nextLock;
        });
        if (next <= 0 && nextLock <= 0) {
          timer.cancel();
        }
      });
    }
  }

  String get _otpCode => _otpControllers.map((c) => c.text).join();

  String get _normalizedEmail => _emailController.text.trim().toLowerCase();

  String get _normalizedPhone {
    final raw = _phoneController.text.trim();
    if (raw.isEmpty) return '';
    return IndonesianPhoneNumberFormatter.toNormalized08(raw);
  }

  Future<void> _handleSendOtp({bool isResend = false}) async {
    if (_isLoading || _lockRemainingSeconds > 0) return;
    if (isResend && _remainingSeconds > 0) return;

    final email = _normalizedEmail;
    final phone = _normalizedPhone;
    if (email.isEmpty && phone.isEmpty) {
      setState(
        () => _errorMessage =
            'Silakan masukkan alamat email atau nomor WhatsApp terdaftar.',
      );
      return;
    }
    if (email.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _errorMessage = 'Format alamat email tidak valid.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final res = await ApiService.sendOtp(
      noTelepon: _normalizedPhone,
      email: email,
      purpose: 'reset_pin',
    );

    if (!mounted) return;

    final int? ttlSeconds =
        (res['cooldown_seconds'] ?? res['ttl_seconds']) as int?;
    final bool isLocked = res['is_locked'] == true;
    final int? lockSeconds = res['lock_seconds'] as int?;

    if (res['success'] == true) {
      final effectiveTtl =
          (ttlSeconds != null && ttlSeconds > 0) ? ttlSeconds : 60;
      _otpExpiresAtEpochMs =
          RegistrationDraftService.computeExpiryEpochMsFromTtl(effectiveTtl);
      _otpLockedUntilEpochMs = null;
      _otpVerifiedToken = null;
      _verifiedOtp = '';
      setState(() {
        _isLoading = false;
        _step = _ForgotPinStep.verifyOtp;
      });
      _syncRemainingFromExpiry();
      await _saveDraft();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (res['message'] ?? 'Kode OTP reset PIN telah dikirim ke email.')
                .toString(),
          ),
          backgroundColor: AppColors.primaryBlue,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      if (isLocked && lockSeconds != null && lockSeconds > 0) {
        _otpLockedUntilEpochMs =
            RegistrationDraftService.computeExpiryEpochMsFromTtl(lockSeconds);
        _syncRemainingFromExpiry();
      } else if (ttlSeconds != null && ttlSeconds > 0) {
        _otpExpiresAtEpochMs =
            RegistrationDraftService.computeExpiryEpochMsFromTtl(ttlSeconds);
        _syncRemainingFromExpiry();
      }
      setState(() {
        _isLoading = false;
        _errorMessage =
            (res['message'] ?? 'Gagal mengirim kode OTP ke email.').toString();
      });
    }
  }

  Future<void> _handleVerifyOtp() async {
    if (_isLoading) return;
    if (_lockRemainingSeconds > 0) {
      setState(() {
        _errorMessage =
            'Verifikasi OTP dikunci sementara. Tunggu $_lockRemainingSeconds detik.';
      });
      return;
    }

    final code = _otpCode.trim();
    if (code.length < _otpLength) {
      setState(() => _errorMessage = 'Masukkan 6-digit kode OTP lengkap.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final res = await ApiService.verifyOtp(
      noTelepon: _normalizedPhone,
      email: _normalizedEmail,
      otp: code,
      purpose: 'reset_pin',
    );

    if (!mounted) return;

    if (res['success'] == true) {
      _countdownTimer?.cancel();
      final token =
          (res['otp_verified_token'] ?? res['verification_token'])
              ?.toString()
              .trim();
      setState(() {
        _isLoading = false;
        _verifiedOtp = code;
        _otpVerifiedToken = (token != null && token.isNotEmpty) ? token : null;
        _step = _ForgotPinStep.resetPin;
      });
      await _saveDraft();
    } else {
      final bool isLocked = res['is_locked'] == true;
      final int? lockSeconds = res['lock_seconds'] as int?;
      if (isLocked && lockSeconds != null && lockSeconds > 0) {
        _otpLockedUntilEpochMs =
            RegistrationDraftService.computeExpiryEpochMsFromTtl(lockSeconds);
        _syncRemainingFromExpiry();
        await _saveDraft();
      }
      if (!mounted) return;
      final rawMsg = (res['message'] ?? '').toString().trim();
      final statusCode = res['statusCode'];
      final displayMsg = rawMsg.isNotEmpty
          ? ((statusCode != null && !rawMsg.contains('HTTP'))
              ? '[HTTP $statusCode] $rawMsg'
              : rawMsg)
          : 'Verifikasi OTP gagal${statusCode != null ? ' (HTTP $statusCode)' : ''}.';
      setState(() {
        _isLoading = false;
        _errorMessage = displayMsg;
      });
    }
  }

  Future<void> _handleResetPin() async {
    if (_isLoading) return;
    if (_verifiedOtp.length != _otpLength) {
      setState(() {
        _step = _ForgotPinStep.verifyOtp;
        _errorMessage = 'Selesaikan verifikasi OTP 6 digit terlebih dahulu.';
      });
      return;
    }

    final newPin = _newPinController.text.trim();
    final confirmPin = _confirmPinController.text.trim();

    if (newPin.length != 6 || !RegExp(r'^\d{6}$').hasMatch(newPin)) {
      setState(
        () => _errorMessage = 'PIN baru harus terdiri dari 6 digit angka.',
      );
      return;
    }
    if (confirmPin != newPin) {
      setState(() => _errorMessage = 'Konfirmasi PIN baru tidak cocok.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final res = await ApiService.resetPin(
      noTelepon: _normalizedPhone,
      email: _normalizedEmail,
      otp: _verifiedOtp,
      otpVerifiedToken: _otpVerifiedToken,
      newPin: newPin,
      newPinConfirmation: confirmPin,
    );

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (res['success'] == true) {
      await _clearDraft();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (res['message'] ?? 'PIN berhasil diperbarui. Silakan masuk.')
                .toString(),
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      final rawMsg = (res['message'] ?? '').toString().trim();
      final statusCode = res['statusCode'];
      final displayMsg = rawMsg.isNotEmpty
          ? ((statusCode != null && !rawMsg.contains('HTTP'))
              ? '[HTTP $statusCode] $rawMsg'
              : rawMsg)
          : 'Gagal memperbarui PIN${statusCode != null ? ' (HTTP $statusCode)' : ''}.';
      setState(() {
        _errorMessage = displayMsg;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      appBar: AppBar(
        title: const Text(
          'Lupa PIN',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.textHeadline,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.borderLight),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x06000000),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildStepHeader(),
                    const SizedBox(height: 18),
                    if (_step == _ForgotPinStep.enterEmail)
                      _buildEmailStep()
                    else if (_step == _ForgotPinStep.verifyOtp)
                      _buildOtpStep()
                    else
                      _buildResetPinStep(),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepHeader() {
    final IconData icon;
    final String title;
    final String subtitle;

    switch (_step) {
      case _ForgotPinStep.enterEmail:
        icon = Icons.mark_email_unread_outlined;
        title = 'Reset PIN via Email';
        subtitle =
            'Masukkan email yang terdaftar pada akun Anda untuk menerima kode OTP reset PIN.';
      case _ForgotPinStep.verifyOtp:
        icon = Icons.verified_user_outlined;
        title = 'Verifikasi OTP Email';
        subtitle =
            'Masukkan 6-digit kode OTP yang dikirim ke ${_emailController.text.trim()}. Anda aman keluar aplikasi untuk mengecek email.';
      case _ForgotPinStep.resetPin:
        icon = Icons.lock_reset_rounded;
        title = 'Buat PIN Baru';
        subtitle =
            'Masukkan 6-digit PIN keamanan baru Anda lalu konfirmasi ulang.';
    }

    return Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(
            color: AppColors.badgeBackground,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primaryBlue, size: 26),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textHeadline,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.textSubtitle,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _buildEmailStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Email Terdaftar *',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textHeadline,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.inputBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderLight),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: TextField(
            key: const ValueKey('forgot_pin_email_field'),
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: const InputDecoration(
              icon: Icon(Icons.email_outlined, color: AppColors.textSubtitle),
              hintText: 'cth. budi@email.com',
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Nomor WhatsApp (Opsional)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textHeadline,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.inputBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderLight),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: TextField(
            key: const ValueKey('forgot_pin_phone_field'),
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9\-]')),
              const IndonesianPhoneNumberFormatter(),
            ],
            decoration: const InputDecoration(
              icon: Icon(Icons.phone_android_rounded, color: AppColors.textSubtitle),
              hintText: '0812-3456-7890',
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: _isLoading ? null : () => _handleSendOtp(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    'Kirim OTP Email',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpStep() {
    final bool isLocked = _lockRemainingSeconds > 0;
    final bool canResend = _remainingSeconds <= 0 && !isLocked && !_isLoading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(_otpLength, (idx) {
            return SizedBox(
              width: 44,
              height: 52,
              child: TextField(
                key: ValueKey('forgot_pin_otp_field_$idx'),
                controller: _otpControllers[idx],
                focusNode: _otpFocusNodes[idx],
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 1,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  filled: true,
                  fillColor: AppColors.inputBackground,
                  contentPadding: EdgeInsets.zero,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.dividerColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppColors.primaryBlue,
                      width: 1.8,
                    ),
                  ),
                ),
                onChanged: (val) {
                  if (_errorMessage != null) {
                    setState(() => _errorMessage = null);
                  }
                  _saveDraft();
                  if (val.isNotEmpty && idx < _otpLength - 1) {
                    _otpFocusNodes[idx + 1].requestFocus();
                  } else if (val.isEmpty && idx > 0) {
                    _otpFocusNodes[idx - 1].requestFocus();
                  }
                },
              ),
            );
          }),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: (_isLoading || isLocked) ? null : _handleVerifyOtp,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    'Verifikasi OTP',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: canResend ? () => _handleSendOtp(isResend: true) : null,
          icon: const Icon(Icons.refresh_rounded, size: 17),
          label: Text(
            isLocked
                ? 'Terkunci ($_lockRemainingSeconds dtk)'
                : (_remainingSeconds > 0
                    ? 'Kirim Ulang OTP ($_remainingSeconds dtk)'
                    : 'Kirim Ulang OTP'),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildResetPinStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'PIN Baru (6 Digit) *',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textHeadline,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.inputBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderLight),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              const Icon(Icons.lock_outline_rounded, color: AppColors.textSubtitle),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  key: const ValueKey('forgot_pin_new_pin_field'),
                  controller: _newPinController,
                  keyboardType: TextInputType.number,
                  obscureText: _obscureNewPin,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 3.0,
                  ),
                  decoration: const InputDecoration(
                    hintText: '••••••',
                    counterText: '',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  _obscureNewPin
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.textSubtitle,
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscureNewPin = !_obscureNewPin),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Konfirmasi PIN Baru (6 Digit) *',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textHeadline,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.inputBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderLight),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              const Icon(Icons.lock_outline_rounded, color: AppColors.textSubtitle),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  key: const ValueKey('forgot_pin_confirm_pin_field'),
                  controller: _confirmPinController,
                  keyboardType: TextInputType.number,
                  obscureText: _obscureConfirmPin,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 3.0,
                  ),
                  decoration: const InputDecoration(
                    hintText: '••••••',
                    counterText: '',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  _obscureConfirmPin
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.textSubtitle,
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirmPin = !_obscureConfirmPin),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _handleResetPin,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    'Simpan PIN Baru',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
