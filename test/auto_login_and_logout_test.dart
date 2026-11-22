import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acpair_pelanggan/main.dart';
import 'package:acpair_pelanggan/screens/login_screen.dart';
import 'package:acpair_pelanggan/screens/main_navigation_shell.dart';
import 'package:acpair_pelanggan/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    ApiService.client = http.Client();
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

        ApiService.client = MockClient((request) async {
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

        expect(find.byType(LoginScreen), findsOneWidget);
        expect(await ApiService.hasActiveSession(), isFalse);
        expect(await ApiService.getToken(), isNull);
        expect(await ApiService.getUserId(), isNull);
      },
    );
  });
}
