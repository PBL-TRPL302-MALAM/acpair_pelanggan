import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acpair_pelanggan/screens/auth/location_confirmation_screen.dart';
import 'package:acpair_pelanggan/screens/profile/customer_profile_screen.dart';
import 'package:acpair_pelanggan/services/api_service.dart';
import 'package:acpair_pelanggan/services/location_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    ApiService.client = http.Client();
  });

  group('ApiService Register & Profil Pelanggan', () {
    test(
      'registerPelanggan mengirim nama, no_telepon, pin, alamat_detail, lokasi_lat, lokasi_lng',
      () async {
        Map<String, dynamic>? capturedBody;
        Uri? capturedUri;

        ApiService.client = MockClient((request) async {
          capturedUri = request.url;
          capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({'success': true, 'message': 'Registrasi berhasil'}),
            201,
          );
        });

        final res = await ApiService.registerPelanggan(
          nama: 'Budi Santoso',
          noTelepon: '81234567890',
          pin: '123456',
          alamatDetail: 'Jl. Engku Putri, Batam Centre, Batam',
          lokasiLat: 1.1189,
          lokasiLng: 104.0041,
        );

        expect(res['success'], isTrue);
        expect(capturedUri?.path, endsWith('/auth/register/pelanggan'));
        expect(capturedBody?['nama'], 'Budi Santoso');
        expect(capturedBody?['no_telepon'], '081234567890');
        expect(capturedBody?['pin'], '123456');
        expect(
          capturedBody?['alamat_detail'],
          'Jl. Engku Putri, Batam Centre, Batam',
        );
        expect(capturedBody?['lokasi_lat'], 1.1189);
        expect(capturedBody?['lokasi_lng'], 104.0041);
      },
    );

    test(
      'getPelangganProfil memuat data asli dan menyimpannya ke SharedPreferences',
      () async {
        SharedPreferences.setMockInitialValues({
          'token': 'test-token',
          'user_id': '42',
        });

        ApiService.client = MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, endsWith('/pelanggan/42/profil'));
          expect(request.headers['Authorization'], 'Bearer test-token');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 42,
                'nama': 'Andi Pratama',
                'no_telepon': '081299887766',
                'alamat_detail': 'Perum Legenda Malaka Blok A1, Batam',
                'lokasi_lat': 1.1055,
                'lokasi_lng': 104.0512,
                'total_unit_ac': 5,
                'total_servis_selesai': 9,
              },
            }),
            200,
          );
        });

        final res = await ApiService.getPelangganProfil('42');
        expect(res['success'], isTrue);
        final data = res['data'] as Map<String, dynamic>;
        expect(data['nama'], 'Andi Pratama');
        expect(data['no_telepon'], '081299887766');
        expect(data['alamat_detail'], 'Perum Legenda Malaka Blok A1, Batam');
        expect(data['lokasi_lat'], 1.1055);
        expect(data['lokasi_lng'], 104.0512);
        expect(data['total_unit_ac'], 5);
        expect(data['total_servis_selesai'], 9);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('user_nama'), 'Andi Pratama');
        expect(prefs.getString('saved_alamat'),
            'Perum Legenda Malaka Blok A1, Batam');
        expect(prefs.getDouble('saved_lat'), 1.1055);
        expect(prefs.getDouble('saved_lng'), 104.0512);
      },
    );

    test(
      'updatePelangganProfil mengirim PUT /pelanggan/{id}/profil dan perbarui SharedPreferences',
      () async {
        SharedPreferences.setMockInitialValues({
          'token': 'test-token',
          'user_id': '42',
          'user_nama': 'Andi Pratama',
        });

        Map<String, dynamic>? capturedBody;

        ApiService.client = MockClient((request) async {
          expect(request.method, 'PUT');
          expect(request.url.path, endsWith('/pelanggan/42/profil'));
          capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Profil berhasil diperbarui',
              'data': {
                'nama': 'Andi Wijaya',
                'alamat_detail': 'Jl. Raja H. Fisabilillah, Batam',
                'lokasi_lat': 1.1234,
                'lokasi_lng': 104.0456,
              },
            }),
            200,
          );
        });

        final res = await ApiService.updatePelangganProfil(
          id: '42',
          nama: 'Andi Wijaya',
          alamatDetail: 'Jl. Raja H. Fisabilillah, Batam',
          lokasiLat: 1.1234,
          lokasiLng: 104.0456,
        );

        expect(res['success'], isTrue);
        expect(capturedBody?['nama'], 'Andi Wijaya');
        expect(
          capturedBody?['alamat_detail'],
          'Jl. Raja H. Fisabilillah, Batam',
        );
        expect(capturedBody?['lokasi_lat'], 1.1234);
        expect(capturedBody?['lokasi_lng'], 104.0456);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('user_nama'), 'Andi Wijaya');
        expect(prefs.getString('saved_alamat'),
            'Jl. Raja H. Fisabilillah, Batam');
        expect(prefs.getDouble('saved_lat'), 1.1234);
        expect(prefs.getDouble('saved_lng'), 104.0456);
      },
    );
  });

  group('UI Profil Saya & Langkah 2 Registrasi', () {
    testWidgets(
      'CustomerProfileScreen menampilkan data API asli tanpa email dummy & angka dummy',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(440, 920);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'token': 'test-token',
          'user_id': '7',
          'user_nama': 'Rina Kusuma',
          'user_no_telepon': '081377665544',
        });

        ApiService.client = MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path.endsWith('/pelanggan/7/profil')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 7,
                  'nama': 'Rina Kusuma',
                  'no_telepon': '081377665544',
                  'alamat_detail': 'Perumahan Sukajadi, Batam',
                  'lokasi_lat': 1.1011,
                  'lokasi_lng': 104.0322,
                  'total_unit_ac': 2,
                  'total_servis_selesai': 6,
                },
              }),
              200,
            );
          }
          if (request.method == 'PUT' &&
              request.url.path.endsWith('/pelanggan/7/profil')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'success': true,
                'message': 'Nama berhasil diperbarui!',
                'data': body,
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

        expect(find.text('Rina Kusuma'), findsOneWidget);
        expect(find.text('081377665544'), findsOneWidget);
        expect(find.text('Perumahan Sukajadi, Batam'), findsOneWidget);
        expect(find.text('2 Unit'), findsWidgets);
        expect(find.text('6 Selesai'), findsOneWidget);

        // Pastikan tidak ada teks dummy email / nama / angka lama
        expect(find.text('fauzi.saputra@example.com'), findsNothing);
        expect(find.text('Fauzi Saputra'), findsNothing);
        expect(find.text('14 Selesai'), findsNothing);

        // Buka dialog Ubah Profil Pelanggan dan pastikan input Email dihapus
        await tester.tap(find.text('Ubah'));
        await tester.pumpAndSettle();

        expect(find.text('Ubah Profil Pelanggan'), findsOneWidget);
        expect(find.text('Nama Lengkap'), findsOneWidget);
        expect(find.text('Email'), findsNothing);

        // Ubah nama dan simpan -> PUT /pelanggan/7/profil
        final nameField = find.byType(TextField).first;
        await tester.enterText(nameField, 'Rina Kusuma Baru');
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(find.text('Rina Kusuma Baru'), findsOneWidget);
        expect(find.text('Nama berhasil diperbarui!'), findsOneWidget);
      },
    );

    testWidgets(
      'LocationConfirmationScreen menampilkan FlutterMap, data Langkah 1 asli, tanpa dummy Jakarta Selatan',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          const MaterialApp(
            home: LocationConfirmationScreen(
              customerName: 'Siti Rahma',
              customerPhone: '81277001122',
              customerPin: '654321',
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(FlutterMap), findsOneWidget);
        expect(find.text('Siti Rahma'), findsOneWidget);
        expect(find.text('+62 81277001122'), findsOneWidget);
        expect(find.textContaining('Jakarta Selatan'), findsNothing);
        expect(find.textContaining('Gandaria'), findsNothing);
        expect(find.textContaining('Dwiki'), findsNothing);

        // Pastikan LocationService default Batam benar
        expect(LocationService.defaultBatamLat, 1.1189);
        expect(LocationService.defaultBatamLng, 104.0041);
      },
    );
  });
}
