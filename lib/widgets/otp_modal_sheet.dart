import 'dart:async';
import 'package:flutter/material.dart';
import '../data/mock_auth_data.dart';
import '../theme/app_colors.dart';

class OtpModalSheet extends StatefulWidget {
  final String phoneNumber;
  final Function(MockUserData user) onLoginSuccess;

  const OtpModalSheet({
    super.key,
    required this.phoneNumber,
    required this.onLoginSuccess,
  });

  @override
  State<OtpModalSheet> createState() => _OtpModalSheetState();
}

class _OtpModalSheetState extends State<OtpModalSheet> {
  final List<TextEditingController> _controllers =
      List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());

  int _resendCountdown = 60;
  Timer? _timer;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startCountdown();
    // Auto-focus first box
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes[0].requestFocus();
    });
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _resendCountdown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCountdown > 0) {
        setState(() => _resendCountdown--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (var c in _controllers) {
      c.dispose();
    }
    for (var f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _otpCode => _controllers.map((c) => c.text).join();

  Future<void> _verifyOtp() async {
    final code = _otpCode;
    if (code.length < 4) {
      setState(() => _errorMessage = "Masukkan 4-digit kode OTP lengkap.");
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await MockAuthRepository.verifyOtp(
      rawPhone: widget.phoneNumber,
      otp: code,
    );

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (result["success"] == true) {
      final user = result["user"] as MockUserData;
      Navigator.of(context).pop();
      widget.onLoginSuccess(user);
    } else {
      setState(() {
        _errorMessage = result["message"] as String;
      });
    }
  }

  void _fillDemoOtp() {
    for (int i = 0; i < 4; i++) {
      _controllers[i].text = MockAuthRepository.defaultOtp[i];
    }
    setState(() => _errorMessage = null);
    _verifyOtp();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
            // Handle bar
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),

            // Shield icon badge
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.badgeBackground,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.mark_chat_unread_rounded,
                color: AppColors.primaryBlue,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),

            // Title
            const Text(
              "Verifikasi Kode Masuk",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textHeadline,
              ),
            ),
            const SizedBox(height: 8),

            // Subtitle
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSubtitle,
                  height: 1.4,
                ),
                children: [
                  const TextSpan(text: "Kode 4-digit dikirim resmi via WhatsApp ke\n"),
                  TextSpan(
                    text: "+62 ${widget.phoneNumber}",
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textHeadline,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Demo Shortcut Chip
            InkWell(
              onTap: _fillDemoOtp,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.bolt, size: 16, color: Color(0xFF0284C7)),
                    SizedBox(width: 4),
                    Text(
                      "Isi Cepat Demo OTP (1234)",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 4-Digit Input Boxes
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                return Container(
                  width: 58,
                  height: 62,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: AppColors.inputBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _controllers[index].text.isNotEmpty
                          ? AppColors.primaryBlue
                          : const Color(0xFFE2E8F0),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: TextField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textHeadline,
                      ),
                      cursorColor: AppColors.primaryBlue,
                      decoration: const InputDecoration(
                        counterText: '',
                        border: InputBorder.none,
                      ),
                      onChanged: (val) {
                        setState(() => _errorMessage = null);
                        if (val.isNotEmpty && index < 3) {
                          _focusNodes[index + 1].requestFocus();
                        } else if (val.isEmpty && index > 0) {
                          _focusNodes[index - 1].requestFocus();
                        }
                        if (_otpCode.length == 4) {
                          _verifyOtp();
                        }
                      },
                    ),
                  ),
                );
              }),
            ),

            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 24),

            // Confirm Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _verifyOtp,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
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
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        "Verifikasi & Masuk",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // Resend Code timer
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "Tidak menerima kode? ",
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSubtitle,
                  ),
                ),
                if (_resendCountdown > 0)
                  Text(
                    "Kirim ulang dalam ${_resendCountdown}s",
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSubtitle,
                    ),
                  )
                else
                  InkWell(
                    onTap: _startCountdown,
                    child: const Text(
                      "Kirim Ulang",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    ),
  );
  }
}
