import 'package:flutter/material.dart';
import '../data/order_manager.dart';
import 'api_service.dart';

/// Mengelola sesi autentikasi global dan auto-logout saat menerima HTTP 401
/// pada endpoint terproteksi.
class AuthSessionManager {
  AuthSessionManager._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static bool _isForcingLogout = false;
  static DateTime? _lastForceLogoutAt;
  static const Duration _cooldown = Duration(seconds: 2);

  @visibleForTesting
  static bool get isForcingLogout => _isForcingLogout;

  /// Mereset guard/cooldown (misalnya setelah login berhasil atau untuk unit test).
  static void resetGuard() {
    _isForcingLogout = false;
    _lastForceLogoutAt = null;
  }

  /// Menghapus sesi lokal, mereset state aktif, mengarahkan ke `/login`
  /// dengan menghapus seluruh stack navigasi, dan menampilkan pesan singkat.
  static Future<void> forceLogout() async {
    final now = DateTime.now();
    if (_isForcingLogout) return;
    if (_lastForceLogoutAt != null &&
        now.difference(_lastForceLogoutAt!) < _cooldown) {
      return;
    }

    _isForcingLogout = true;
    _lastForceLogoutAt = now;

    try {
      await ApiService.clearSession();
      OrderManager.cancelOrder();

      final navState = navigatorKey.currentState;
      if (navState != null) {
        navState.pushNamedAndRemoveUntil('/login', (route) => false);
      }

      final messenger = scaffoldMessengerKey.currentState;
      if (messenger != null) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Sesi berakhir, silakan login ulang.'),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } finally {
      _isForcingLogout = false;
    }
  }
}
