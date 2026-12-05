import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acpair_pelanggan/data/order_manager.dart';
import 'package:acpair_pelanggan/screens/login_screen.dart';
import 'package:acpair_pelanggan/screens/profile/customer_profile_screen.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/avatar_picker_sheet.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/profile_header_card.dart';
import 'package:acpair_pelanggan/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    OrderManager.cancelOrder();
  });

  tearDown(() {
    ApiService.client = http.Client();
    CustomerProfileScreen.pickImageOverride = null;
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
      '3. Ganti foto profil via Kamera & Galeri mengirim ke endpoint Laravel, memperbarui avatar & persisten, serta menangani batal/error',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(440, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'token': 'tok-foto-10',
          'user_id': '10',
          'id': '10',
          'user_nama': 'Testing User',
        });

        // 1x1 PNG valid bytes
        final validPngBytes = Uint8List.fromList([
          0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
          0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
          0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
          0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
          0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
          0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
          0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
          0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
          0x42, 0x60, 0x82,
        ]);

        bool uploadCalled = false;
        bool shouldFailUpload = false;
        String? serverSavedFotoUrl;

        ApiService.client = MockClient((request) async {
          if (request.method == 'POST' &&
              request.url.path.endsWith('/pelanggan/10/foto-profil')) {
            uploadCalled = true;
            if (shouldFailUpload) {
              return http.Response(
                jsonEncode({
                  'success': false,
                  'message': 'Ukuran atau format gambar ditolak server.',
                }),
                422,
              );
            }
            serverSavedFotoUrl =
                'http://127.0.0.1:8000/api/pelanggan/10/foto-profil?v=pelanggan_10_baru.png';
            return http.Response(
              jsonEncode({
                'success': true,
                'message': 'Foto profil pelanggan berhasil disimpan.',
                'data': {
                  'id': 10,
                  'nama': 'Testing User',
                  'foto_profil': serverSavedFotoUrl,
                  'foto_profil_url': serverSavedFotoUrl,
                  'foto_profil_path': 'profile/pelanggan_10_baru.png',
                },
              }),
              200,
            );
          }

          if (request.method == 'GET' &&
              request.url.path.endsWith('/pelanggan/10/profil')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 10,
                  'nama': 'Testing User',
                  'foto_profil': serverSavedFotoUrl,
                  'foto_profil_url': serverSavedFotoUrl,
                },
              }),
              200,
            );
          }

          return http.Response(
            jsonEncode({'success': true, 'data': []}),
            200,
          );
        });

        await tester.pumpWidget(
          const MaterialApp(
            home: CustomerProfileScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Skenario A: Pembatalan pilih gambar (Kamera -> null)
        ImageSource? capturedSource;
        CustomerProfileScreen.pickImageOverride = (source) async {
          capturedSource = source;
          return null;
        };

        await tester.tap(find.byIcon(Icons.camera_alt_rounded).first);
        await tester.pumpAndSettle();

        expect(find.byType(AvatarPickerSheet), findsOneWidget);
        expect(find.text('Pilih Foto Profil'), findsOneWidget);
        expect(find.text('Ambil Foto dari Kamera'), findsOneWidget);
        expect(find.text('Pilih dari Galeri'), findsOneWidget);

        await tester.tap(find.text('Ambil Foto dari Kamera'));
        await tester.pumpAndSettle();

        expect(capturedSource, ImageSource.camera);
        expect(find.text('Pemilihan foto profil dibatalkan.'), findsOneWidget);

        // Skenario B: Error upload dari Galeri
        shouldFailUpload = true;
        CustomerProfileScreen.pickImageOverride = (source) async {
          capturedSource = source;
          return XFile.fromData(
            validPngBytes,
            name: 'avatar_gagal.png',
            mimeType: 'image/png',
          );
        };

        await tester.tap(find.byIcon(Icons.camera_alt_rounded).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pilih dari Galeri'));
        await tester.pumpAndSettle();

        expect(capturedSource, ImageSource.gallery);
        expect(uploadCalled, isTrue);
        expect(
          find.text('Ukuran atau format gambar ditolak server.'),
          findsOneWidget,
        );

        // Skenario C: Upload berhasil dari Galeri & tersimpan di SharedPreferences
        shouldFailUpload = false;
        await tester.tap(find.byIcon(Icons.camera_alt_rounded).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pilih dari Galeri'));
        await tester.pumpAndSettle();

        expect(
          find.text('Foto profil pelanggan berhasil disimpan.'),
          findsOneWidget,
        );

        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getString('user_foto_profil'),
          contains('/api/pelanggan/10/foto-profil?v=pelanggan_10_baru.png'),
        );

        // Pastikan ProfileHeaderCard merender foto profil terbaru
        final headerCard = tester.widget<ProfileHeaderCard>(
          find.byType(ProfileHeaderCard),
        );
        expect(
          headerCard.profile.fotoProfil,
          contains('/api/pelanggan/10/foto-profil?v=pelanggan_10_baru.png'),
        );

        // Skenario D: Muat ulang halaman Profil Saya -> URL foto profil tetap muncul
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          const MaterialApp(
            home: CustomerProfileScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final reloadedHeader = tester.widget<ProfileHeaderCard>(
          find.byType(ProfileHeaderCard),
        );
        expect(
          reloadedHeader.profile.fotoProfil,
          contains('/api/pelanggan/10/foto-profil?v=pelanggan_10_baru.png'),
        );

        // Buka InvoiceHistorySheet dan uji tombol Unduh PDF tetap berfungsi
        await tester.drag(find.byType(ListView).last, const Offset(0, -300));
        await tester.pumpAndSettle();

        final invoiceTile = find.text('Riwayat E-Invoice & Kuitansi');
        expect(invoiceTile, findsOneWidget);
        await tester.tap(invoiceTile);
        await tester.pumpAndSettle();

        expect(find.text('INV/2025/02/1201'), findsOneWidget);
        await tester.tap(find.text('INV/2025/02/1201'));
        await tester.pumpAndSettle();

        expect(find.text('Unduh PDF'), findsOneWidget);
        await tester.tap(find.text('Unduh PDF'));
        await tester.pumpAndSettle();

        expect(
          find.text('Fitur unduh kuitansi PDF (INV/2025/02/1201) sedang disiapkan.'),
          findsOneWidget,
        );
      },
    );
  });
}
