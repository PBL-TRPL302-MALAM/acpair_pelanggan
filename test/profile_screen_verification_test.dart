import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acpair_pelanggan/data/order_manager.dart';
import 'package:acpair_pelanggan/screens/login_screen.dart';
import 'package:acpair_pelanggan/screens/profile/customer_profile_screen.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/avatar_picker_sheet.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/invoice_history_sheet.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/profile_header_card.dart';
import 'package:acpair_pelanggan/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    OrderManager.cancelOrder();
  });

  tearDown(() {
    ApiService.client = http.Client();
  });

  group('Verifikasi Tab Profil Pelanggan AcPair', () {
    testWidgets(
      '1. Data profil (nama, no_telepon, alamat tersimpan) memuat data asli dari sesi & API tanpa teks dummy',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'token': 'tok-valid-123',
          'user_id': '25',
          'id': '25',
          'user_nama': 'Budi Santoso',
          'nama': 'Budi Santoso',
          'user_no_telepon': '081298765432',
          'no_telepon': '081298765432',
          'saved_alamat': 'Ruko Batam Centre Blok C No. 5',
          'saved_lat': 1.1290,
          'saved_lng': 104.0530,
        });

        ApiService.client = MockClient((request) async {
          if (request.url.path.endsWith('/pelanggan/25/profil')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 25,
                  'nama': 'Budi Santoso Asli',
                  'no_telepon': '081298765432',
                  'foto_profil': null,
                  'alamat_detail': 'Ruko Batam Centre Blok C No. 5, Batam',
                  'lokasi_lat': 1.1290,
                  'lokasi_lng': 104.0530,
                  'total_unit_ac': 3,
                  'total_servis_selesai': 5,
                },
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/unit-ac')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 1,
                    'pelanggan_id': 25,
                    'jenis_ac': 'Split Wall',
                    'kapasitas_pk': '1 PK',
                    'merek': 'Daikin',
                    'catatan': 'Ruang Tamu',
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        });

        await tester.pumpWidget(
          const MaterialApp(
            home: CustomerProfileScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Nama & Telepon Asli tampil
        expect(find.text('Budi Santoso Asli'), findsOneWidget);
        expect(find.text('081298765432'), findsOneWidget);
        expect(find.text('✓ Terverifikasi'), findsOneWidget);

        // Alamat Asli tampil
        expect(
          find.text('Ruko Batam Centre Blok C No. 5, Batam'),
          findsOneWidget,
        );

        // Stats unit & servis selesai asli dari API
        expect(find.text('1 Unit'), findsWidgets); // 1 unit fetched from API
        expect(find.text('5 Selesai'), findsOneWidget);

        // Pastikan tidak ada data dummy/mocking lama
        expect(find.text('fauzi.saputra@example.com'), findsNothing);
        expect(find.text('Fauzi Saputra'), findsNothing);
        expect(find.text('14 Selesai'), findsNothing);
      },
    );

    testWidgets(
      '2. Tombol Keluar / Logout membersihkan seluruh sesi dan redirect ke halaman Login',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'token': 'tok-login-sesi',
          'user_id': '88',
          'id': '88',
          'user_nama': 'Pengguna Logout',
          'nama': 'Pengguna Logout',
          'user_no_telepon': '081122334455',
          'no_telepon': '081122334455',
          'role': 'pelanggan',
          'user_role': 'pelanggan',
          'saved_alamat': 'Nongsa, Batam',
          'saved_lat': 1.1700,
          'saved_lng': 104.1000,
        });

        ApiService.client = MockClient((request) async {
          return http.Response(
            jsonEncode({'success': true, 'data': {}}),
            200,
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            routes: {
              '/login': (_) => const LoginScreen(),
            },
            home: const CustomerProfileScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Scroll ke bawah untuk menampilkan tombol 'Keluar dari Akun'
        await tester.drag(find.byType(ListView).last, const Offset(0, -600));
        await tester.pumpAndSettle();

        final logoutBtn = find.text('Keluar dari Akun');
        expect(logoutBtn, findsOneWidget);
        await tester.tap(logoutBtn);
        await tester.pumpAndSettle();

        // Dialog konfirmasi logout muncul
        expect(find.text('Keluar dari Akun?'), findsOneWidget);
        expect(find.text('Ya, Keluar'), findsOneWidget);

        // Konfirmasi keluar
        await tester.tap(find.text('Ya, Keluar'));
        await tester.pumpAndSettle();

        // Diarahkan ke halaman login
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(CustomerProfileScreen), findsNothing);

        // Verifikasi SharedPreferences telah bersih
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('token'), isNull);
        expect(prefs.getString('user_id'), isNull);
        expect(prefs.getString('id'), isNull);
        expect(prefs.getString('user_nama'), isNull);
        expect(prefs.getString('nama'), isNull);
        expect(prefs.getString('user_no_telepon'), isNull);
        expect(prefs.getString('no_telepon'), isNull);
        expect(prefs.getString('role'), isNull);
        expect(prefs.getString('saved_alamat'), isNull);
      },
    );

    testWidgets(
      '3. Fitur pelengkap yang belum aktif (ubah foto profil & unduh kuitansi) menampilkan pesan yang jelas',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'user_id': '10',
          'user_nama': 'Testing User',
        });

        ApiService.client = MockClient((request) async {
          return http.Response(
            jsonEncode({'success': true, 'data': {}}),
            200,
          );
        });

        await tester.pumpWidget(
          const MaterialApp(
            home: CustomerProfileScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Buka AvatarPickerSheet via kamera ikon di foto profil
        final cameraIcon = find.byIcon(Icons.camera_alt_rounded).first;
        expect(cameraIcon, findsOneWidget);
        await tester.tap(cameraIcon);
        await tester.pumpAndSettle();

        // AvatarPickerSheet terbuka
        expect(find.text('Pilih Foto Profil'), findsOneWidget);
        expect(find.text('Ambil Foto dari Kamera'), findsOneWidget);

        // Ketuk opsi Kamera
        await tester.tap(find.text('Ambil Foto dari Kamera'));
        await tester.pumpAndSettle();

        // Pesan jelas bahwa fitur kamera belum aktif
        expect(
          find.text('Fitur ubah foto profil dari kamera belum aktif saat ini.'),
          findsOneWidget,
        );

        // Buka InvoiceHistorySheet dan uji tombol Unduh PDF
        await tester.drag(find.byType(ListView).last, const Offset(0, -300));
        await tester.pumpAndSettle();

        final invoiceTile = find.text('Riwayat E-Invoice & Kuitansi');
        expect(invoiceTile, findsOneWidget);
        await tester.tap(invoiceTile);
        await tester.pumpAndSettle();

        // Buka salah satu detail invoice
        expect(find.text('INV/2025/02/1201'), findsOneWidget);
        await tester.tap(find.text('INV/2025/02/1201'));
        await tester.pumpAndSettle();

        expect(find.text('Unduh PDF'), findsOneWidget);
        await tester.tap(find.text('Unduh PDF'));
        await tester.pumpAndSettle();

        // Pesan jelas bahwa unduh PDF sedang disiapkan
        expect(
          find.text('Fitur unduh kuitansi PDF (INV/2025/02/1201) sedang disiapkan.'),
          findsOneWidget,
        );
      },
    );
  });
}
