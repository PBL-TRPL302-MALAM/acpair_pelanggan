import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acpair_pelanggan/data/order_manager.dart';
import 'package:acpair_pelanggan/models/home_content_models.dart';
import 'package:acpair_pelanggan/main.dart';
import 'package:acpair_pelanggan/screens/login_screen.dart';
import 'package:acpair_pelanggan/screens/main_navigation_shell.dart';
import 'package:acpair_pelanggan/services/api_service.dart';
import 'package:acpair_pelanggan/services/auth_session_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    ApiService.client = http.Client();
    OrderManager.cancelOrder();
    AuthSessionManager.resetGuard();
  });

  group('Auto-Login & Logout dengan SharedPreferences', () {
    testWidgets(
      '1. Jika SharedPreferences kosong, AuthSessionGate mengarahkan ke LoginScreen',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(const ACPairApp());
        expect(find.byType(SplashScreen), findsOneWidget);
        expect(find.text('AcPair'), findsOneWidget);
        expect(find.text('DIGITAL AC SOLUTIONS'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 1600));
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(MainNavigationShell), findsNothing);
      },
    );

    testWidgets(
      '2. Jika token dan user_id/id tersedia di SharedPreferences, langsung ke MainNavigationShell tanpa menampilkan LoginScreen',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({
          'token': 'session-token-valid',
          'user_id': '12',
          'user_nama': 'Pelanggan Auto Login',
          'user_no_telepon': '081234567890',
        });

        ApiService.client = MockClient((request) async {
          if (request.url.path.endsWith('/layanan')) {
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          }
          if (request.url.path.endsWith('/orders')) {
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          }
          if (request.url.path.endsWith('/unit-ac')) {
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          }
          if (request.url.path.endsWith('/profil')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 12,
                  'nama': 'Pelanggan Auto Login',
                  'no_telepon': '081234567890',
                  'alamat_detail': 'Batam Centre',
                  'total_unit_ac': 0,
                  'total_servis_selesai': 0,
                },
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        await tester.pumpWidget(const ACPairApp());
        await tester.pumpAndSettle();

        expect(find.byType(MainNavigationShell), findsOneWidget);
        expect(find.byType(LoginScreen), findsNothing);
        expect(find.text('Halo, Pelanggan Auto Login'), findsOneWidget);
      },
    );

    testWidgets(
      '3. Tombol Logout di Profil menghapus sesi SharedPreferences dan mengarahkan ke /login via pushNamedAndRemoveUntil',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'token': 'session-token-valid',
          'user_id': '12',
          'id': '12',
          'user_nama': 'Pelanggan Auto Login',
          'user_no_telepon': '081234567890',
        });

        bool logoutEndpointCalled = false;
        String? logoutAuthHeader;
        ApiService.client = MockClient((request) async {
          if (request.url.path.endsWith('/auth/logout') &&
              request.method == 'POST') {
            logoutEndpointCalled = true;
            logoutAuthHeader = request.headers['Authorization'];
            return http.Response(jsonEncode({'success': true}), 200);
          }
          return http.Response(jsonEncode({'success': true, 'data': []}), 200);
        });

        await tester.pumpWidget(const ACPairApp());
        await tester.pumpAndSettle();

        // Pindah ke tab Profil
        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();

        // Scroll ke bawah dan ketuk Keluar dari Akun
        await tester.drag(find.byType(ListView).last, const Offset(0, -600));
        await tester.pumpAndSettle();

        final logoutBtn = find.text('Keluar dari Akun');
        expect(logoutBtn, findsOneWidget);
        await tester.tap(logoutBtn);
        await tester.pumpAndSettle();

        // Konfirmasi Ya, Keluar
        await tester.tap(find.text('Ya, Keluar'));
        await tester.pumpAndSettle();

        expect(logoutEndpointCalled, isTrue);
        expect(logoutAuthHeader, 'Bearer session-token-valid');
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(await ApiService.hasActiveSession(), isFalse);
        expect(await ApiService.getToken(), isNull);
        expect(await ApiService.getUserId(), isNull);
      },
    );

    testWidgets(
      '3b. Tombol Logout tetap membersihkan sesi dan ke /login meski POST /auth/logout gagal/timeout',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'token': 'session-token-expired',
          'user_id': '12',
          'id': '12',
          'user_nama': 'Pelanggan Offline',
          'user_no_telepon': '081234567890',
        });
        const sampleOrder = ActiveOrderModel(
          orderId: 'ORD-8821',
          serviceTitle: 'Cuci AC 2 Unit',
          serviceDetail: '2x Cuci AC Daikin 1 PK',
          technicianName: 'Mas Adi Nugroho',
          technicianRating: 4.9,
          vehiclePlate: 'Vario B 4921 TXC',
          certification: 'Mitra BNSP',
          etaMinutes: 12,
          etaTime: '14:15 WIB',
        );
        OrderManager.startSearchingOrder(customOrder: sampleOrder);

        ApiService.client = MockClient((request) async {
          if (request.url.path.endsWith('/auth/logout')) {
            throw Exception('Network error');
          }
          return http.Response(jsonEncode({'success': true, 'data': []}), 200);
        });

        await tester.pumpWidget(const ACPairApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();

        await tester.drag(find.byType(ListView).last, const Offset(0, -600));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Keluar dari Akun'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Ya, Keluar'));
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        expect(
          find.text('Sesi berakhir, silakan login ulang.'),
          findsNothing,
        );
        expect(await ApiService.hasActiveSession(), isFalse);
        expect(await ApiService.getToken(), isNull);
        expect(await ApiService.getUserId(), isNull);
        expect(OrderManager.hasActiveOrder.value, isFalse);
      },
    );

    testWidgets(
      '4. HTTP 401 pada endpoint terproteksi menjalankan forceLogout(), hapus sesi, reset OrderManager, ke LoginScreen, dan tampilkan SnackBar',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'token': 'expired-token-123',
          'user_id': '12',
          'id': '12',
          'user_nama': 'Pelanggan Expired',
          'user_no_telepon': '081234567890',
        });
        const sampleOrder = ActiveOrderModel(
          orderId: 'ORD-8821',
          serviceTitle: 'Cuci AC 2 Unit',
          serviceDetail: '2x Cuci AC Daikin 1 PK',
          technicianName: 'Mas Adi Nugroho',
          technicianRating: 4.9,
          vehiclePlate: 'Vario B 4921 TXC',
          certification: 'Mitra BNSP',
          etaMinutes: 12,
          etaTime: '14:15 WIB',
        );
        OrderManager.startSearchingOrder(customOrder: sampleOrder);
        expect(OrderManager.hasActiveOrder.value, isTrue);

        ApiService.client = MockClient((request) async {
          if (request.url.path.endsWith('/layanan') ||
              request.url.path.endsWith('/orders') ||
              request.url.path.endsWith('/unit-ac') ||
              request.url.path.endsWith('/profil')) {
            return http.Response(
              jsonEncode({'message': 'Unauthenticated.'}),
              401,
            );
          }
          return http.Response('{}', 200);
        });

        await tester.pumpWidget(const ACPairApp());
        await tester.pumpAndSettle();

        // Pastikan langsung diarahkan ke LoginScreen dan tidak bisa back
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(MainNavigationShell), findsNothing);
        expect(
          AuthSessionManager.navigatorKey.currentState?.canPop(),
          isFalse,
        );

        // Pastikan SnackBar tampil
        expect(
          find.text('Sesi berakhir, silakan login ulang.'),
          findsOneWidget,
        );

        // Pastikan sesi dan OrderManager sudah dibersihkan
        expect(await ApiService.hasActiveSession(), isFalse);
        expect(await ApiService.getToken(), isNull);
        expect(await ApiService.getUserId(), isNull);
        expect(OrderManager.hasActiveOrder.value, isFalse);
      },
    );

    test(
      '5. HTTP 401 pada endpoint login, register, OTP, dan reset PIN TIDAK memicu forceLogout()',
      () async {
        SharedPreferences.setMockInitialValues({
          'token': 'existing-token',
          'user_id': '12',
        });

        ApiService.client = MockClient((request) async {
          return http.Response(jsonEncode({'message': 'Unauthorized'}), 401);
        });

        await ApiService.login(noTelepon: '081234567890', pin: '123456');
        await ApiService.sendOtp(noTelepon: '081234567890', purpose: 'register');
        await ApiService.verifyOtp(
          noTelepon: '081234567890',
          otp: '123456',
          purpose: 'register',
        );
        await ApiService.resetPin(
          noTelepon: '081234567890',
          email: 'test@example.com',
          otp: '123456',
          otpVerifiedToken: 'tok',
          newPin: '654321',
          newPinConfirmation: '654321',
        );
        await ApiService.registerPelanggan(
          nama: 'Test',
          noTelepon: '081234567890',
          pin: '123456',
          otpVerificationToken: 'reg-tok',
        );

        // Sesi tidak boleh dihapus oleh endpoint autentikasi publik
        expect(await ApiService.getToken(), 'existing-token');
        expect(await ApiService.getUserId(), '12');
      },
    );

    test(
      '6. Guard mencegah pemanggilan ganda forceLogout() saat beberapa request 401 bersamaan',
      () async {
        SharedPreferences.setMockInitialValues({
          'token': 'expired-token',
          'user_id': '12',
        });

        int requestCount = 0;
        ApiService.client = MockClient((request) async {
          requestCount++;
          return http.Response(jsonEncode({'message': 'Unauthenticated'}), 401);
        });

        // Jalankan beberapa request terproteksi secara bersamaan
        await Future.wait([
          ApiService.getLayanan().then<void>((_) {}, onError: (_) {}),
          ApiService.getPelangganProfil('12').then<void>((_) {}, onError: (_) {}),
          ApiService.getNotifications().then<void>((_) {}, onError: (_) {}),
        ]);

        expect(requestCount, 3);
        expect(AuthSessionManager.isForcingLogout, isFalse);
        expect(await ApiService.getToken(), isNull);
      },
    );
  });
}
