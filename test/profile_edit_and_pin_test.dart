import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acpair_pelanggan/screens/profile/customer_profile_screen.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/change_pin_sheet.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/edit_profile_sheet.dart';
import 'package:acpair_pelanggan/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    ApiService.client = http.Client();
  });

  group('Edit Profil & Ubah PIN Pelanggan', () {
    testWidgets(
      'Edit Profil mengirim nama, no_telepon, alamat dengan Bearer token & refresh profil',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'token': 'tok-bearer-999',
          'user_id': '25',
          'user_nama': 'Budi Lama',
          'user_no_telepon': '081200001111',
          'saved_alamat': 'Jl. Lama No. 1',
          'saved_lat': 1.1290,
          'saved_lng': 104.0530,
        });

        String currentNama = 'Budi Lama';
        String currentPhone = '081200001111';
        String currentAlamat = 'Jl. Lama No. 1';
        String? capturedAuthHeader;
        Map<String, dynamic>? capturedPutPayload;
        int getProfileCalls = 0;

        ApiService.client = MockClient((request) async {
          if (request.url.path.endsWith('/pelanggan/25/profil') &&
              request.method == 'GET') {
            getProfileCalls++;
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 25,
                  'nama': currentNama,
                  'no_telepon': currentPhone,
                  'alamat_detail': currentAlamat,
                  'lokasi_lat': 1.1290,
                  'lokasi_lng': 104.0530,
                  'total_unit_ac': 1,
                  'total_servis_selesai': 2,
                },
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/pelanggan/25/profil') &&
              request.method == 'PUT') {
            capturedAuthHeader = request.headers['Authorization'];
            capturedPutPayload =
                jsonDecode(request.body) as Map<String, dynamic>;
            currentNama = capturedPutPayload!['nama'] as String;
            currentPhone = capturedPutPayload!['no_telepon'] as String;
            currentAlamat = capturedPutPayload!['alamat_detail'] as String;
            return http.Response(
              jsonEncode({
                'success': true,
                'message': 'Data berhasil disimpan',
                'data': {
                  'id': 25,
                  'nama': currentNama,
                  'no_telepon': currentPhone,
                  'alamat_detail': currentAlamat,
                  'lokasi_lat': 1.1290,
                  'lokasi_lng': 104.0530,
                },
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/unit-ac')) {
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          }
          return http.Response('{}', 404);
        });

        await tester.pumpWidget(
          const MaterialApp(home: CustomerProfileScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('AcPair • Versi 1.0.2'), findsOneWidget);

        await tester.drag(find.byType(ListView), const Offset(0, -350));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Edit Profil'));
        await tester.pumpAndSettle();

        expect(find.byType(EditProfileSheet), findsOneWidget);

        final fields = find.descendant(
          of: find.byType(EditProfileSheet),
          matching: find.byType(TextField),
        );
        await tester.enterText(fields.at(0), 'Budi Baru');
        await tester.enterText(fields.at(1), '081299998888');
        await tester.enterText(fields.at(2), 'Jl. Baru No. 99, Batam');

        await tester.tap(find.text('Simpan Perubahan'));
        await tester.pumpAndSettle();

        expect(capturedAuthHeader, 'Bearer tok-bearer-999');
        expect(capturedPutPayload?['nama'], 'Budi Baru');
        expect(capturedPutPayload?['no_telepon'], '081299998888');
        expect(capturedPutPayload?['alamat_detail'], 'Jl. Baru No. 99, Batam');
        expect(getProfileCalls, greaterThanOrEqualTo(2));
        expect(find.text('Budi Baru'), findsOneWidget);
        expect(find.text('081299998888'), findsOneWidget);
      },
    );

    testWidgets(
      'Ubah PIN menampilkan error validasi server (PIN lama salah) dan berhasil saat valid',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'token': 'tok-bearer-999',
          'user_id': '25',
          'user_nama': 'Budi',
          'user_no_telepon': '081200001111',
        });

        String? capturedAuthHeader;

        ApiService.client = MockClient((request) async {
          if (request.url.path.endsWith('/pelanggan/25/profil')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 25,
                  'nama': 'Budi',
                  'no_telepon': '081200001111',
                  'alamat_detail': 'Batam',
                },
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/unit-ac')) {
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          }
          if (request.url.path.endsWith('/pelanggan/25/ubah-pin') &&
              request.method == 'POST') {
            capturedAuthHeader = request.headers['Authorization'];
            final payload = jsonDecode(request.body) as Map<String, dynamic>;
            if (payload['pin_lama'] != '123456') {
              return http.Response(
                jsonEncode({
                  'success': false,
                  'message': 'PIN saat ini yang Anda masukkan tidak sesuai.',
                }),
                422,
              );
            }
            return http.Response(
              jsonEncode({
                'success': true,
                'message': 'PIN keamanan berhasil diperbarui.',
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        });

        await tester.pumpWidget(
          const MaterialApp(home: CustomerProfileScreen()),
        );
        await tester.pumpAndSettle();

        await tester.drag(find.byType(ListView), const Offset(0, -350));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Ubah PIN'));
        await tester.pumpAndSettle();

        expect(find.byType(ChangePinSheet), findsOneWidget);

        final fields = find.descendant(
          of: find.byType(ChangePinSheet),
          matching: find.byType(TextField),
        );
        await tester.enterText(fields.at(0), '000000');
        await tester.enterText(fields.at(1), '654321');
        await tester.enterText(fields.at(2), '654321');

        await tester.tap(find.text('Simpan PIN Baru'));
        await tester.pumpAndSettle();

        expect(capturedAuthHeader, 'Bearer tok-bearer-999');
        expect(
          find.text('PIN saat ini yang Anda masukkan tidak sesuai.'),
          findsOneWidget,
        );
        expect(find.byType(ChangePinSheet), findsOneWidget);

        await tester.enterText(fields.at(0), '123456');
        await tester.tap(find.text('Simpan PIN Baru'));
        await tester.pumpAndSettle();

        expect(find.byType(ChangePinSheet), findsNothing);
        expect(
          find.text('PIN keamanan berhasil diperbarui.'),
          findsOneWidget,
        );
      },
    );
  });
}
