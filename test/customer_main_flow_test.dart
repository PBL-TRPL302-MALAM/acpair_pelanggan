import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acpair_pelanggan/screens/activity/customer_activity_screen.dart';
import 'package:acpair_pelanggan/screens/auth/customer_register_screen.dart';
import 'package:acpair_pelanggan/screens/login_screen.dart';
import 'package:acpair_pelanggan/screens/order/order_booking_wizard_screen.dart';
import 'package:acpair_pelanggan/screens/profile/customer_profile_screen.dart';
import 'package:acpair_pelanggan/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    ApiService.client = http.Client();
  });

  group('1. Login Error Spesifik & Tombol Daftar pada NOT_REGISTERED', () {
    testWidgets(
      'HTTP 404 NOT_REGISTERED menampilkan pesan API & tombol Daftar menuju Registrasi',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        ApiService.client = MockClient((request) async {
          return http.Response(
            jsonEncode({
              'success': false,
              'code': 'NOT_REGISTERED',
              'message':
                  'Nomor telepon belum terdaftar. Silakan daftar akun terlebih dahulu.',
            }),
            404,
          );
        });

        await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
        await tester.pumpAndSettle();

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), '81234560000');
        await tester.enterText(fields.at(1), '123456');
        await tester.pump();

        final loginBtn = find.widgetWithText(ElevatedButton, 'Masuk ke Akun');
        await tester.ensureVisible(loginBtn);
        await tester.tap(loginBtn);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Nomor telepon belum terdaftar. Silakan daftar akun terlebih dahulu.',
          ),
          findsOneWidget,
        );
        final daftarAction = find.widgetWithText(SnackBarAction, 'Daftar');
        expect(daftarAction, findsOneWidget);

        await tester.tap(daftarAction);
        await tester.pumpAndSettle();

        expect(find.byType(CustomerRegisterScreen), findsOneWidget);
      },
    );

    testWidgets('HTTP 401 WRONG_PIN menampilkan pesan PIN salah tanpa tombol Daftar',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      ApiService.client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'code': 'WRONG_PIN',
            'message': 'PIN yang Anda masukkan salah.',
          }),
          401,
        );
      });

      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '81234567890');
      await tester.enterText(fields.at(1), '000000');
      await tester.pump();

      final loginBtn = find.widgetWithText(ElevatedButton, 'Masuk ke Akun');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pumpAndSettle();

      expect(find.text('PIN yang Anda masukkan salah.'), findsOneWidget);
      expect(find.widgetWithText(SnackBarAction, 'Daftar'), findsNothing);
    });
  });

  group('2. Unit AC Saya (GET & POST /pelanggan/{id}/unit-ac)', () {
    testWidgets(
      'Memuat unit AC asli dari API dan menambah unit AC baru via POST',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(440, 920);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'token': 'tok-123',
          'user_id': '10',
          'user_nama': 'Budi Batam',
          'user_no_telepon': '081200001111',
        });

        Map<String, dynamic>? createdPayload;
        final List<Map<String, dynamic>> dbUnits = [
          {
            'id': 101,
            'pelanggan_id': 10,
            'jenis_ac': 'Split Wall',
            'merek': 'Daikin',
            'kapasitas_pk': '1 PK',
            'catatan': 'Kamar Utama',
          },
        ];

        ApiService.client = MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path.endsWith('/pelanggan/10/profil')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 10,
                  'nama': 'Budi Batam',
                  'no_telepon': '081200001111',
                  'alamat_detail': 'Batam Centre',
                  'lokasi_lat': 1.1189,
                  'lokasi_lng': 104.0041,
                  'total_unit_ac': dbUnits.length,
                  'total_servis_selesai': 1,
                },
              }),
              200,
            );
          }
          if (request.method == 'GET' &&
              request.url.path.endsWith('/pelanggan/10/unit-ac')) {
            return http.Response(
              jsonEncode({'success': true, 'data': dbUnits}),
              200,
            );
          }
          if (request.method == 'POST' &&
              request.url.path.endsWith('/pelanggan/10/unit-ac')) {
            createdPayload = jsonDecode(request.body) as Map<String, dynamic>;
            final newRow = {
              'id': 102,
              'pelanggan_id': 10,
              ...createdPayload!,
            };
            dbUnits.insert(0, newRow);
            return http.Response(
              jsonEncode({
                'success': true,
                'message': 'Unit AC berhasil ditambahkan',
                'data': newRow,
              }),
              201,
            );
          }
          return http.Response('{}', 404);
        });

        await tester.pumpWidget(
          const MaterialApp(home: CustomerProfileScreen()),
        );
        await tester.pumpAndSettle();

        // Buka sheet Unit AC Saya
        await tester.tap(find.text('Unit AC Saya'));
        await tester.pumpAndSettle();

        expect(find.text('Merek: Daikin'), findsOneWidget);
        expect(find.text('Kamar Utama'), findsOneWidget);
        // Tidak ada data dummy lama
        expect(find.text('Panasonic Eco-Navi'), findsNothing);
        expect(find.text('LG Dual Cool Inverter'), findsNothing);

        // Tambah unit AC baru
        await tester.tap(find.text('Daftarkan Unit AC Baru'));
        await tester.pumpAndSettle();

        final textFields = find.byType(TextField);
        await tester.enterText(textFields.at(0), 'Sharp');
        await tester.enterText(textFields.at(1), 'Ruang Tamu');
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(createdPayload?['jenis_ac'], 'Split Wall');
        expect(createdPayload?['merek'], 'Sharp');
        expect(createdPayload?['kapasitas_pk'], '1 PK');
        expect(createdPayload?['catatan'], 'Ruang Tamu');
        expect(find.text('Unit AC berhasil ditambahkan'), findsOneWidget);
      },
    );
  });

  group('3 & 4. Pemesanan Servis AC (POST /orders) & Tab Aktivitas (GET /orders)', () {
    testWidgets(
      'OrderBookingWizard memuat layanan, unit AC, alamat profil -> POST /orders -> ke Tab Aktivitas',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'token': 'tok-abc',
          'user_id': '15',
          'user_nama': 'Citra Dewi',
          'user_no_telepon': '081311223344',
          'saved_alamat': 'Perum KDA Batam Centre Blok B2',
          'saved_lat': 1.1195,
          'saved_lng': 104.0550,
        });

        Map<String, dynamic>? submittedOrder;

        ApiService.client = MockClient((request) async {
          if (request.method == 'GET' && request.url.path.endsWith('/layanan')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 3,
                    'nama_layanan': 'Cuci AC Standar',
                    'harga': 75000,
                    'deskripsi': 'Pembersihan filter dan evaporator',
                  },
                ],
              }),
              200,
            );
          }
          if (request.method == 'GET' &&
              request.url.path.endsWith('/pelanggan/15/unit-ac')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 21,
                    'pelanggan_id': 15,
                    'jenis_ac': 'Split Wall',
                    'merek': 'Gree',
                    'kapasitas_pk': '1.5 PK',
                    'catatan': 'Kamar Anak',
                  },
                ],
              }),
              200,
            );
          }
          if (request.method == 'GET' &&
              request.url.path.endsWith('/pelanggan/15/profil')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 15,
                  'nama': 'Citra Dewi',
                  'no_telepon': '081311223344',
                  'alamat_detail': 'Perum KDA Batam Centre Blok B2',
                  'lokasi_lat': 1.1195,
                  'lokasi_lng': 104.0550,
                  'total_unit_ac': 1,
                  'total_servis_selesai': 0,
                },
              }),
              200,
            );
          }
          if (request.method == 'POST' && request.url.path.endsWith('/orders')) {
            submittedOrder = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'success': true,
                'message': 'Pesanan berhasil dibuat',
                'data': {
                  'id': 88,
                  ...submittedOrder!,
                  'nama_layanan': 'Cuci AC Standar',
                  'nama_teknisi': null,
                  'status': 'menunggu_teknisi',
                  'biaya_utama': 75000,
                  'biaya_tambahan_total': 0,
                  'biaya_final': 75000,
                },
              }),
              201,
            );
          }
          if (request.method == 'GET' &&
              request.url.path.endsWith('/pelanggan/15/orders')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 88,
                    'pelanggan_id': 15,
                    'teknisi_id': null,
                    'unit_ac_id': 21,
                    'layanan_id': 3,
                    'nama_layanan': 'Cuci AC Standar',
                    'nama_teknisi': null,
                    'lokasi_lat': 1.1195,
                    'lokasi_lng': 104.0550,
                    'alamat_detail': 'Perum KDA Batam Centre Blok B2',
                    'jadwal': '2026-11-20 10:00:00',
                    'status': 'menunggu_teknisi',
                    'metode_pembayaran': 'qris',
                    'biaya_utama': 75000,
                    'biaya_tambahan_total': 0,
                    'biaya_final': 75000,
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        });

        await tester.pumpWidget(
          const MaterialApp(home: OrderBookingWizardScreen()),
        );
        await tester.pumpAndSettle();

        // Step 1: layanan dan unit AC dari API tampil
        expect(find.text('Cuci AC Standar'), findsOneWidget);
        expect(find.text('Split Wall - Gree (1.5 PK)'), findsOneWidget);
        expect(find.text('Rp 75.000'), findsWidgets);

        // Lanjut ke Step 2
        await tester.tap(find.text('Lanjut ke Jadwal'));
        await tester.pumpAndSettle();

        // Lanjut ke Step 3
        await tester.tap(find.text('Lanjut ke Rincian'));
        await tester.pump(const Duration(milliseconds: 350));

        // Alamat dari profil otomatis terisi
        expect(find.text('Perum KDA Batam Centre Blok B2'), findsOneWidget);

        // Konfirmasi Pesanan -> POST /orders
        await tester.tap(find.text('Konfirmasi Pesanan'));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(submittedOrder, isNotNull);
        expect(submittedOrder?['pelanggan_id'], 15);
        expect(submittedOrder?['layanan_id'], 3);
        expect(submittedOrder?['unit_ac_id'], 21);
        expect(submittedOrder?['lokasi_lat'], 1.1195);
        expect(submittedOrder?['lokasi_lng'], 104.0550);
        expect(
          submittedOrder?['alamat_detail'],
          'Perum KDA Batam Centre Blok B2',
        );
        expect(submittedOrder?['metode_pembayaran'], 'qris');

        // SnackBar hijau & navigasi ke Tab Aktivitas
        expect(
          find.text('Pesanan berhasil dibuat, menunggu teknisi'),
          findsOneWidget,
        );
        expect(find.byType(CustomerActivityScreen), findsOneWidget);
        expect(find.text('#ORD-88'), findsOneWidget);
        expect(find.text('(menunggu_teknisi)'), findsOneWidget);
        expect(find.text('Cuci AC Standar'), findsWidgets);
        expect(find.text('Perum KDA Batam Centre Blok B2'), findsOneWidget);
        expect(find.text('Rp 75.000'), findsWidgets);
      },
    );
  });
}
