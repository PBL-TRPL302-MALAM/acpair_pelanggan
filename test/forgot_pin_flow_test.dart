import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:acpair_pelanggan/screens/auth/forgot_pin_screen.dart';
import 'package:acpair_pelanggan/services/api_service.dart';

void main() {
  late http.Client originalClient;

  setUp(() {
    originalClient = ApiService.client;
  });

  tearDown(() {
    ApiService.client = originalClient;
  });

  testWidgets('Alur Lupa PIN: kirim OTP email -> verifikasi OTP -> simpan PIN baru',
      (WidgetTester tester) async {
    final List<String> paths = [];
    Map<String, dynamic>? resetPayload;

    ApiService.client = MockClient((request) async {
      paths.add(request.url.path);
      if (request.method == 'POST' &&
          request.url.path.endsWith('/auth/otp/send')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'OTP dikirim',
            'data': {'ttl_seconds': 60},
          }),
          200,
        );
      }
      if (request.method == 'POST' &&
          request.url.path.endsWith('/auth/otp/verify')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'OTP valid',
            'otp_verified_token': 'reset-pin-verified-token-777',
          }),
          200,
        );
      }
      if (request.method == 'POST' &&
          request.url.path.endsWith('/auth/pin/reset')) {
        resetPayload = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({'success': true, 'message': 'PIN berhasil diperbarui'}),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: ForgotPinScreen(initialPhone: '081234567890'),
      ),
    );

    // Step 1: Masukkan email & kirim OTP
    await tester.enterText(
      find.byKey(const ValueKey('forgot_pin_email_field')),
      'budi@example.com',
    );
    await tester.tap(find.text('Kirim OTP Email'));
    await tester.pumpAndSettle();

    // Step 2: Masukkan 6 digit OTP & verifikasi
    expect(find.text('Verifikasi OTP Email'), findsOneWidget);
    const otp = '112233';
    for (int i = 0; i < 6; i++) {
      await tester.enterText(
        find.byKey(ValueKey('forgot_pin_otp_field_$i')),
        otp[i],
      );
    }
    await tester.tap(find.text('Verifikasi OTP'));
    await tester.pumpAndSettle();

    // Step 3: Masukkan PIN baru 6 digit + konfirmasi
    expect(find.text('Buat PIN Baru'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('forgot_pin_new_pin_field')),
      '654321',
    );
    await tester.enterText(
      find.byKey(const ValueKey('forgot_pin_confirm_pin_field')),
      '654321',
    );
    await tester.tap(find.text('Simpan PIN Baru'));
    await tester.pumpAndSettle();

    expect(paths.length, 3);
    expect(paths[0], endsWith('/auth/otp/send'));
    expect(paths[1], endsWith('/auth/otp/verify'));
    expect(paths[2], endsWith('/auth/pin/reset'));
    expect(resetPayload?['email'], 'budi@example.com');
    expect(resetPayload?['role'], 'pelanggan');
    expect(resetPayload?['purpose'], 'reset_pin');
    expect(resetPayload?['otp'], '112233');
    expect(resetPayload?['otp_verified_token'], 'reset-pin-verified-token-777');
    expect(resetPayload?['pin'], '654321');
    expect(resetPayload?['pin_baru'], '654321');
    expect(resetPayload?['pin_confirmation'], '654321');
    expect(resetPayload?['pin_baru_confirmation'], '654321');
  });
}
