import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/api_service.dart';
import '../../services/registration_draft_service.dart';
import '../../theme/app_colors.dart';
import '../login_screen.dart';

class RegistrationOtpScreen extends StatefulWidget {
  static const String routeName = '/register-otp';

  final RegistrationDraft? draft;

  const RegistrationOtpScreen({super.key, this.draft});

  @override
  State<RegistrationOtpScreen> createState() => _RegistrationOtpScreenState();
}

class _RegistrationOtpScreenState extends State<RegistrationOtpScreen>
    with WidgetsBindingObserver {
  static const int _otpLength = 6;

  final List<TextEditingController> _controllers =
      List.generate(_otpLength, (_) => TextEditingController());
  final List<FocusNode> _focusNodes =
      List.generate(_otpLength, (_) => FocusNode());

  RegistrationDraft? _draft;
  int _remainingSeconds = 0;
  int _lockRemainingSeconds = 0;
  Timer? _countdownTimer;
  bool _isInitializing = true;
  bool _isResending = false;
  bool _isVerifying = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initDraftAndOtp();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _persistDraftInput();
    } else if (state == AppLifecycleState.resumed) {
      // Sinkronkan sisa waktu cooldown/TTL dari timestamp tersimpan tanpa
      // me-reset atau mengirim ulang kode OTP secara otomatis.
      _syncRemainingFromDraft();
    }
  }

  Future<void> _initDraftAndOtp() async {
    RegistrationDraft? draft = widget.draft;
    if (draft != null) {
      final saved = await RegistrationDraftService.loadDraft();
      if (saved != null &&
          saved.noTelepon == draft.noTelepon &&
          saved.otpExpiresAtEpochMs != null &&
          draft.otpExpiresAtEpochMs == null) {
        draft = draft.copyWith(
          otpExpiresAtEpochMs: saved.otpExpiresAtEpochMs,
          otpInput: saved.otpInput,
        );
      }
      await RegistrationDraftService.saveDraft(draft);
    } else {
      draft = await RegistrationDraftService.loadDraft();
    }

    if (!mounted) return;

    if (draft == null) {
      setState(() {
        _isInitializing = false;
        _errorMessage =
            'Data draft registrasi tidak ditemukan. Silakan ulangi pendaftaran.';
      });
      return;
    }

    _applySavedOtpInput(draft.otpInput);

    setState(() {
      _draft = draft;
      _isInitializing = false;
    });

    _syncRemainingFromDraft();

    // Hanya kirim OTP awal jika belum pernah dikirim untuk draft ini.
    if (draft.otpExpiresAtEpochMs == null) {
      await _sendOtp(isResend: false);
    }
  }

  void _applySavedOtpInput(String? savedInput) {
    if (savedInput == null || savedInput.isEmpty) return;
    final digits = savedInput.replaceAll(RegExp(r'\D'), '');
    for (int i = 0; i < _otpLength && i < digits.length; i++) {
      _controllers[i].text = digits[i];
    }
  }

  void _persistDraftInput({bool clearVerification = false}) {
    final draft = _draft;
    if (draft == null) return;
    final currentCode = _otpCode;
    final updated = draft.copyWith(
      otpInput: currentCode,
      clearOtpVerification: clearVerification,
    );
    _draft = updated;
    RegistrationDraftService.saveDraft(updated);
  }

  void _syncRemainingFromDraft() {
    final draft = _draft;
    if (draft == null) return;

    final remaining = draft.remainingCooldownSeconds();
    final lockRemaining = draft.remainingLockSeconds();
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
        final next = _draft?.remainingCooldownSeconds() ?? 0;
        final nextLock = _draft?.remainingLockSeconds() ?? 0;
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

  String get _otpCode => _controllers.map((c) => c.text).join();

  Future<void> _sendOtp({required bool isResend}) async {
    final draft = _draft;
    if (draft == null || _isResending || _isVerifying) return;
    if (_lockRemainingSeconds > 0) return;
    if (isResend && _remainingSeconds > 0) return;

    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    final result = await ApiService.sendOtp(
      noTelepon: draft.noTelepon,
      email: draft.email,
      purpose: 'register',
    );

    if (!mounted) return;

    final int? ttlSeconds =
        (result['cooldown_seconds'] ?? result['ttl_seconds']) as int?;
    final bool isLocked = result['is_locked'] == true;
    final int? lockSeconds = result['lock_seconds'] as int?;

    if (result['success'] == true) {
      final effectiveTtl = (ttlSeconds != null && ttlSeconds > 0) ? ttlSeconds : 60;
      final updated = draft.copyWith(
        otpExpiresAtEpochMs:
            RegistrationDraftService.computeExpiryEpochMsFromTtl(effectiveTtl),
        clearOtpLock: true,
        clearOtpVerification: true,
      );
      await RegistrationDraftService.saveDraft(updated);
      if (!mounted) return;

      setState(() {
        _draft = updated;
        _isResending = false;
      });
      _syncRemainingFromDraft();

      if (isResend) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (result['message'] ?? 'Kode OTP baru telah dikirim.').toString(),
            ),
            backgroundColor: AppColors.primaryBlue,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } else {
      var updated = draft;
      bool shouldSync = false;
      if (isLocked && lockSeconds != null && lockSeconds > 0) {
        updated = updated.copyWith(
          otpLockedUntilEpochMs:
              RegistrationDraftService.computeExpiryEpochMsFromTtl(lockSeconds),
        );
        shouldSync = true;
      } else if (ttlSeconds != null && ttlSeconds > 0) {
        updated = updated.copyWith(
          otpExpiresAtEpochMs:
              RegistrationDraftService.computeExpiryEpochMsFromTtl(ttlSeconds),
        );
        shouldSync = true;
      }
      if (shouldSync) {
        await RegistrationDraftService.saveDraft(updated);
        if (mounted) {
          setState(() => _draft = updated);
          _syncRemainingFromDraft();
        }
      }
      if (!mounted) return;
      setState(() {
        _isResending = false;
        _errorMessage =
            (result['message'] ?? 'Gagal mengirim kode OTP.').toString();
      });
    }
  }

  Future<void> _verifyAndRegister() async {
    final draft = _draft;
    if (draft == null || _isVerifying || _isResending) return;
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
      _isVerifying = true;
      _errorMessage = null;
    });

    var activeDraft = draft;
    final bool alreadyVerifiedForCode =
        activeDraft.otpVerified && activeDraft.otpInput == code;

    if (!alreadyVerifiedForCode) {
      final verifyResult = await ApiService.verifyOtp(
        noTelepon: activeDraft.noTelepon,
        email: activeDraft.email,
        otp: code,
        purpose: 'register',
      );

      if (!mounted) return;

      if (verifyResult['success'] != true) {
        final bool isLocked = verifyResult['is_locked'] == true;
        final int? lockSeconds = verifyResult['lock_seconds'] as int?;
        if (isLocked && lockSeconds != null && lockSeconds > 0) {
          final updated = activeDraft.copyWith(
            otpLockedUntilEpochMs:
                RegistrationDraftService.computeExpiryEpochMsFromTtl(lockSeconds),
          );
          await RegistrationDraftService.saveDraft(updated);
          if (mounted) {
            setState(() => _draft = updated);
            _syncRemainingFromDraft();
          }
        }
        if (!mounted) return;
        final rawMessage = (verifyResult['message'] ?? '').toString().trim();
        final statusCode = verifyResult['statusCode'];
        final displayMessage = rawMessage.isNotEmpty
            ? ((statusCode != null && !rawMessage.contains('HTTP'))
                ? '[HTTP $statusCode] $rawMessage'
                : rawMessage)
            : 'Verifikasi OTP gagal${statusCode != null ? ' (HTTP $statusCode)' : ''}.';
        setState(() {
          _isVerifying = false;
          _errorMessage = displayMessage;
        });
        return;
      }

      final String? verificationToken =
          verifyResult['verification_token']?.toString();
      activeDraft = activeDraft.copyWith(
        otpInput: code,
        otpVerified: true,
        otpVerificationToken: verificationToken,
      );
      await RegistrationDraftService.saveDraft(activeDraft);
      if (!mounted) return;
      setState(() => _draft = activeDraft);
    }

    final regResult = await ApiService.registerPelanggan(
      nama: activeDraft.nama,
      noTelepon: activeDraft.noTelepon,
      email: activeDraft.email,
      pin: activeDraft.pin,
      alamatDetail: activeDraft.alamatDetail,
      lokasiLat: activeDraft.lokasiLat,
      lokasiLng: activeDraft.lokasiLng,
      otp: code,
      otpVerificationToken: activeDraft.otpVerificationToken,
    );

    if (!mounted) return;

    if (regResult['success'] == true) {
      await RegistrationDraftService.clearDraft();
      if (!mounted) return;

      setState(() => _isVerifying = false);
      final msg = (regResult['message'] ?? '').toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            msg.isNotEmpty
                ? msg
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
      setState(() {
        _isVerifying = false;
        _errorMessage = (regResult['message'] ??
                'Registrasi gagal. Silakan coba lagi.')
            .toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final bool isLocked = _lockRemainingSeconds > 0;
    final bool canResend =
        _remainingSeconds <= 0 &&
        !isLocked &&
        !_isResending &&
        !_isVerifying &&
        draft != null;

    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      appBar: AppBar(
        title: const Text(
          'Verifikasi OTP',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.textHeadline,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _isVerifying
              ? null
              : () {
                  _persistDraftInput();
                  Navigator.of(context).pop();
                },
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: _isInitializing
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x06000000),
                                blurRadius: 12,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEFF6FF),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.mark_email_read_outlined,
                                  color: AppColors.primaryBlue,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Masukkan Kode OTP',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textHeadline,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                draft != null
                                    ? 'Kode verifikasi dikirim ke ${draft.contactDisplay}. Anda aman keluar aplikasi untuk mengecek email lalu kembali ke halaman ini.'
                                    : 'Data registrasi tidak tersedia.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSubtitle,
                                  height: 1.45,
                                ),
                              ),
                              if (draft != null) ...[
                                const SizedBox(height: 14),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Draft Registrasi: ${draft.nama}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        draft.alamatDetail,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 20),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: List.generate(_otpLength, (idx) {
                                  return SizedBox(
                                    width: 44,
                                    height: 52,
                                    child: TextField(
                                      key: ValueKey('reg_otp_field_$idx'),
                                      controller: _controllers[idx],
                                      focusNode: _focusNodes[idx],
                                      keyboardType: TextInputType.number,
                                      textAlign: TextAlign.center,
                                      maxLength: 1,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0F172A),
                                      ),
                                      decoration: InputDecoration(
                                        counterText: '',
                                        filled: true,
                                        fillColor: const Color(0xFFF8FAFC),
                                        contentPadding: EdgeInsets.zero,
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          borderSide: const BorderSide(
                                            color: Color(0xFFCBD5E1),
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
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
                                        _persistDraftInput(
                                          clearVerification: true,
                                        );
                                        if (val.isNotEmpty &&
                                            idx < _otpLength - 1) {
                                          _focusNodes[idx + 1].requestFocus();
                                        } else if (val.isEmpty && idx > 0) {
                                          _focusNodes[idx - 1].requestFocus();
                                        }
                                      },
                                    ),
                                  );
                                }),
                              ),
                              if (_errorMessage != null) ...[
                                const SizedBox(height: 14),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFFFECACA),
                                    ),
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
                              const SizedBox(height: 18),
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: ElevatedButton(
                                  onPressed:
                                      (draft == null || _isVerifying || isLocked)
                                          ? null
                                          : _verifyAndRegister,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryBlue,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    elevation: 0,
                                  ),
                                  child: _isVerifying
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                          ),
                                        )
                                      : const Text(
                                          'Verifikasi & Daftar',
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextButton.icon(
                                onPressed: canResend
                                    ? () => _sendOtp(isResend: true)
                                    : null,
                                icon: _isResending
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.refresh_rounded, size: 17),
                                label: Text(
                                  _isResending
                                      ? 'Mengirim ulang...'
                                      : (isLocked
                                          ? 'Terkunci ($_lockRemainingSeconds dtk)'
                                          : (_remainingSeconds > 0
                                              ? 'Kirim Ulang OTP ($_remainingSeconds dtk)'
                                              : 'Kirim Ulang OTP')),
                                  style: const TextStyle(
                                    fontSize: 13,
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
        ),
      ),
    );
  }
}
