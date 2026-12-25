import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acpair_pelanggan/screens/auth/registration_otp_screen.dart';
import 'package:acpair_pelanggan/screens/login_screen.dart';
import 'package:acpair_pelanggan/services/api_service.dart';
import 'package:acpair_pelanggan/services/registration_draft_service.dart';

void main() {
  late http.Client originalClient;

  setUp(() {
    originalClient = ApiService.client;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    ApiService.client = originalClient;
  });

  group('RegistrationDraftService', () {
    test('menyimpan, memuat, menghitung TTL, dan menghapus draft tanpa menyentuh auth token', () async {
      SharedPreferences.setMockInitialValues({'token': 'keep-auth-token'});

      final expiryMs = RegistrationDraftService.computeExpiryEpochMsFromTtl(90);
      final draft = RegistrationDraft(
        nama: 'Budi Setiawan',
        noTelepon: '081234567890',
        email: 'budi@example.com',
        pin: '123456',
        alamatDetail: 'Batam Center Blok A',
        lokasiLat: 1.1189,
        lokasiLng: 104.0041,
        otpExpiresAtEpochMs: expiryMs,
      );

      await RegistrationDraftService.saveDraft(draft);
      final loaded = await RegistrationDraftService.loadDraft();

      expect(loaded, isNotNull);
      expect(loaded!.nama, 'Budi Setiawan');
      expect(loaded.noTelepon, '081234567890');
      expect(loaded.email, 'budi@example.com');
      expect(loaded.pin, isEmpty);
      expect(loaded.alamatDetail, 'Batam Center Blok A');
      expect(loaded.lokasiLat, closeTo(1.1189, 1e-6));
      expect(loaded.lokasiLng, closeTo(104.0041, 1e-6));
      expect(loaded.remainingCooldownSeconds(), inInclusiveRange(88, 90));

      final prefsBeforeClear = await SharedPreferences.getInstance();
      final rawDraft = prefsBeforeClear.getString('registration_draft_v1') ?? '';
      final decodedDraft = jsonDecode(rawDraft) as Map<String, dynamic>;
      expect(decodedDraft.containsKey('pin'), isFalse);

      await RegistrationDraftService.clearDraft();
      expect(await RegistrationDraftService.loadDraft(), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('token'), 'keep-auth-token');
    });
  });

  group('RegistrationOtpScreen', () {
    void simulateAppBackgroundAndResume(WidgetTester tester) {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }

    testWidgets('tidak me-reset OTP atau memanggil send saat app resume, dan kirim ulang memanggil POST /auth/otp/send',
        (WidgetTester tester) async {
      int sendCalls = 0;
      ApiService.client = MockClient((request) async {
        if (request.method == 'POST' &&
            request.url.path.endsWith('/auth/otp/send')) {
          sendCalls++;
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'OTP dikirim ulang',
              'data': {'ttl_seconds': 45},
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final draft = RegistrationDraft(
        nama: 'Budi Setiawan',
        noTelepon: '081234567890',
        email: 'budi@example.com',
        pin: '654321',
        alamatDetail: 'Batam Center Blok A',
        lokasiLat: 1.1189,
        lokasiLng: 104.0041,
        otpExpiresAtEpochMs:
            RegistrationDraftService.computeExpiryEpochMsFromTtl(1),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: RegistrationOtpScreen(draft: draft),
        ),
      );
      await tester.pump();

      // Karena otpExpiresAtEpochMs sudah ada, tidak otomatis mengirim ulang
      expect(sendCalls, 0);

      // User mengetik sebagian OTP sebelum keluar aplikasi untuk cek email
      await tester.enterText(find.byKey(const ValueKey('reg_otp_field_0')), '4');
      await tester.enterText(find.byKey(const ValueKey('reg_otp_field_1')), '8');
      await tester.pump();

      // Simulasikan siklus hidup penuh: inactive -> hidden -> paused -> hidden -> inactive -> resumed
      simulateAppBackgroundAndResume(tester);
      await tester.pump();

      // OTP yang sudah diketik tetap utuh dan tidak memicu sendOtp
      expect(sendCalls, 0);
      expect(
        tester.widget<TextField>(find.byKey(const ValueKey('reg_otp_field_0'))).controller?.text,
        '4',
      );
      expect(
        tester.widget<TextField>(find.byKey(const ValueKey('reg_otp_field_1'))).controller?.text,
        '8',
      );

      // Tunggu cooldown 1 detik habis secara real-time lalu tekan Kirim Ulang OTP
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1150)),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Kirim Ulang OTP'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(sendCalls, 1);
      expect(find.textContaining('Kirim Ulang OTP (4'), findsOneWidget);
    });

    testWidgets('memanggil POST /auth/otp/verify sebelum POST /auth/register/pelanggan dan membersihkan draft',
        (WidgetTester tester) async {
      final List<String> callOrder = [];
      Map<String, dynamic>? verifyBody;
      Map<String, dynamic>? registerBody;

      ApiService.client = MockClient((request) async {
        callOrder.add(request.url.path);
        if (request.method == 'POST' &&
            request.url.path.endsWith('/auth/otp/verify')) {
          verifyBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'OTP valid',
              'data': {'otp_verification_token': 'proof-otp-999'},
            }),
            200,
          );
        }
        if (request.method == 'POST' &&
            request.url.path.endsWith('/auth/register/pelanggan')) {
          registerBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({'success': true, 'message': 'Registrasi berhasil'}),
            201,
          );
        }
        return http.Response('{}', 404);
      });

      final draft = RegistrationDraft(
        nama: 'Budi Setiawan',
        noTelepon: '081234567890',
        email: 'budi@example.com',
        pin: '654321',
        alamatDetail: 'Batam Center Blok A',
        lokasiLat: 1.1189,
        lokasiLng: 104.0041,
        otpExpiresAtEpochMs:
            RegistrationDraftService.computeExpiryEpochMsFromTtl(60),
      );
      await RegistrationDraftService.saveDraft(draft);

      await tester.pumpWidget(
        const MaterialApp(
          home: RegistrationOtpScreen(),
        ),
      );
      await tester.pump();

      const otp = '739104';
      for (int i = 0; i < 6; i++) {
        await tester.enterText(
          find.byKey(ValueKey('reg_otp_field_$i')),
          otp[i],
        );
      }
      await tester.pump();

      await tester.tap(find.text('Verifikasi & Daftar'));
      await tester.pumpAndSettle();

      expect(callOrder.length, 2);
      expect(callOrder[0], endsWith('/auth/otp/verify'));
      expect(callOrder[1], endsWith('/auth/register/pelanggan'));
      expect(verifyBody?['otp'], '739104');
      expect(verifyBody?['email'], 'budi@example.com');
      expect(verifyBody?['purpose'], 'register');
      expect(verifyBody?['role'], 'pelanggan');
      expect(registerBody?['email'], 'budi@example.com');
      expect(registerBody?['role'], 'pelanggan');
      expect(registerBody?['otp'], '739104');
      expect(registerBody?['otp_verified_token'], 'proof-otp-999');
      expect(registerBody?['otp_verification_token'], 'proof-otp-999');
      expect(registerBody?['verification_token'], 'proof-otp-999');
      expect(await RegistrationDraftService.loadDraft(), isNull);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('membaca otp_verified_token dari respons Laravel dan mengirimkannya saat registerPelanggan',
        (WidgetTester tester) async {
      Map<String, dynamic>? registerBody;

      ApiService.client = MockClient((request) async {
        if (request.method == 'POST' &&
            request.url.path.endsWith('/auth/otp/verify')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Email berhasil diverifikasi.',
              'email_verified': true,
              'otp_verified_token': 'laravel-otp-verified-token-123',
              'data': {
                'email': 'budi@example.com',
                'role': 'pelanggan',
                'purpose': 'register',
                'email_verified': true,
                'otp_verified_token': 'laravel-otp-verified-token-123',
              },
            }),
            200,
          );
        }
        if (request.method == 'POST' &&
            request.url.path.endsWith('/auth/register/pelanggan')) {
          registerBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({'success': true, 'message': 'Registrasi pelanggan berhasil'}),
            201,
          );
        }
        return http.Response('{}', 404);
      });

      final draft = RegistrationDraft(
        nama: 'Budi Setiawan',
        noTelepon: '081234567890',
        email: 'budi@example.com',
        pin: '654321',
        alamatDetail: 'Batam Center Blok A',
        lokasiLat: 1.1189,
        lokasiLng: 104.0041,
        otpExpiresAtEpochMs:
            RegistrationDraftService.computeExpiryEpochMsFromTtl(60),
      );
      await RegistrationDraftService.saveDraft(draft);

      await tester.pumpWidget(
        const MaterialApp(home: RegistrationOtpScreen()),
      );
      await tester.pump();

      const otp = '739104';
      for (int i = 0; i < 6; i++) {
        await tester.enterText(
          find.byKey(ValueKey('reg_otp_field_$i')),
          otp[i],
        );
      }
      await tester.pump();

      await tester.tap(find.text('Verifikasi & Daftar'));
      await tester.pumpAndSettle();

      expect(
        registerBody?['otp_verified_token'],
        'laravel-otp-verified-token-123',
      );
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('menangani sisa percobaan dan lock sementara tanpa me-reset draft saat app resume',
        (WidgetTester tester) async {
      int verifyCalls = 0;
      ApiService.client = MockClient((request) async {
        if (request.method == 'POST' &&
            request.url.path.endsWith('/auth/otp/verify')) {
          verifyCalls++;
          if (verifyCalls == 1) {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'Kode OTP salah.',
                'data': {'remaining_attempts': 2},
              }),
              422,
            );
          }
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'Terlalu banyak percobaan salah.',
              'data': {'is_locked': true, 'lock_seconds': 30},
            }),
            423,
          );
        }
        return http.Response('{}', 404);
      });

      final draft = RegistrationDraft(
        nama: 'Budi Setiawan',
        noTelepon: '081234567890',
        email: '  Budi@Example.COM  ',
        pin: '654321',
        alamatDetail: 'Batam Center Blok A',
        lokasiLat: 1.1189,
        lokasiLng: 104.0041,
        otpExpiresAtEpochMs:
            RegistrationDraftService.computeExpiryEpochMsFromTtl(60),
      );

      await tester.pumpWidget(
        MaterialApp(home: RegistrationOtpScreen(draft: draft)),
      );
      await tester.pump();

      for (int i = 0; i < 6; i++) {
        await tester.enterText(find.byKey(ValueKey('reg_otp_field_$i')), '0');
      }
      await tester.pump();

      await tester.tap(find.text('Verifikasi & Daftar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Sisa percobaan: 2 kali'), findsOneWidget);

      await tester.tap(find.text('Verifikasi & Daftar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Terkunci ('), findsOneWidget);

      // Simulasikan siklus hidup penuh: inactive -> hidden -> paused -> hidden -> inactive -> resumed
      simulateAppBackgroundAndResume(tester);
      await tester.pump();
      expect(find.textContaining('Terkunci ('), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byKey(const ValueKey('reg_otp_field_0'))).controller?.text,
        '0',
      );
    });
  });
}
