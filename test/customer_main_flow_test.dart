import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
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

  group(
    '5. Persetujuan Biaya Tambahan, Pembayaran QRIS (settlement), dan Rating & Ulasan',
    () {
      testWidgets(
        'Temuan menunggu -> Setujui/Tolak (PATCH /temuan/{id}/respon) memperbarui biaya_tambahan_total & biaya_final',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(440, 1000);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          SharedPreferences.setMockInitialValues({
            'token': 'tok-temuan',
            'user_id': '20',
          });

          Map<String, dynamic>? patchedTemuanBody;

          ApiService.client = MockClient((request) async {
            if (request.method == 'GET' &&
                request.url.path.endsWith('/pelanggan/20/orders')) {
              return http.Response(
                jsonEncode({
                  'success': true,
                  'data': [
                    {
                      'id': 91,
                      'pelanggan_id': 20,
                      'teknisi_id': 4,
                      'unit_ac_id': 11,
                      'layanan_id': 1,
                      'nama_layanan': 'Cuci AC Standar',
                      'nama_teknisi': 'Pak Hendra',
                      'lokasi_lat': 1.1189,
                      'lokasi_lng': 104.0041,
                      'alamat_detail': 'Jl. Engku Putri No. 5, Batam',
                      'jadwal': '2026-11-21 10:00:00',
                      'status': 'dikerjakan',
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
            if (request.method == 'GET' &&
                request.url.path.endsWith('/orders/91/temuan')) {
              return http.Response(
                jsonEncode({
                  'success': true,
                  'data': [
                    {
                      'id': 501,
                      'order_id': 91,
                      'teknisi_id': 4,
                      'deskripsi': 'Ganti Kapasitor Outdoor 35uF Lemah',
                      'estimasi_biaya': 125000,
                      'status_approval': 'menunggu',
                      'status_pembayaran': 'belum_dibayar',
                    },
                  ],
                }),
                200,
              );
            }
            if (request.method == 'PATCH' &&
                request.url.path.endsWith('/temuan/501/respon')) {
              patchedTemuanBody =
                  jsonDecode(request.body) as Map<String, dynamic>;
              return http.Response(
                jsonEncode({
                  'success': true,
                  'message': 'Respon temuan tambahan berhasil disimpan',
                  'data': {
                    'id': 501,
                    'order_id': 91,
                    'teknisi_id': 4,
                    'deskripsi': 'Ganti Kapasitor Outdoor 35uF Lemah',
                    'estimasi_biaya': 125000,
                    'status_approval': 'disetujui',
                    'status_pembayaran': 'belum_dibayar',
                    'biaya_utama': 75000,
                    'biaya_tambahan_total': 125000,
                    'biaya_final': 200000,
                  },
                  'order_summary': {
                    'order_id': 91,
                    'biaya_utama': 75000,
                    'biaya_tambahan_total': 125000,
                    'biaya_final': 200000,
                  },
                }),
                200,
              );
            }
            return http.Response('{}', 404);
          });

          await tester.pumpWidget(
            const MaterialApp(home: CustomerActivityScreen()),
          );
          await tester.pumpAndSettle();

          // Kartu peringatan temuan tampil dengan deskripsi, estimasi_biaya, tombol Setujui & Tolak
          expect(find.text('Temuan Kerusakan Tambahan'), findsOneWidget);
          expect(
            find.text('Ganti Kapasitor Outdoor 35uF Lemah'),
            findsOneWidget,
          );
          expect(find.text('Rp 125.000'), findsOneWidget);
          expect(find.text('Setujui'), findsOneWidget);
          expect(find.text('Tolak'), findsOneWidget);

          // Klik Setujui
          await tester.tap(find.text('Setujui'));
          await tester.pumpAndSettle();

          expect(patchedTemuanBody?['status_approval'], 'disetujui');
          // Biaya tambahan & biaya final otomatis diperbarui ke Rp 125.000 & Rp 200.000
          expect(find.text('Rp 200.000'), findsOneWidget);
          expect(find.text('Biaya Tambahan Disetujui'), findsOneWidget);
        },
      );

      testWidgets(
        'Order selesai -> Bayar Sekarang (QRIS) -> Lunas (settlement) -> Beri Rating & Ulasan -> sembunyikan form rating',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(440, 1100);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          SharedPreferences.setMockInitialValues({
            'token': 'tok-bayar',
            'user_id': '25',
          });

          Map<String, dynamic>? bayarPayload;
          Map<String, dynamic>? ratingPayload;

          ApiService.client = MockClient((request) async {
            if (request.method == 'GET' &&
                request.url.path.endsWith('/pelanggan/25/orders')) {
              return http.Response(
                jsonEncode({
                  'success': true,
                  'data': [
                    {
                      'id': 95,
                      'pelanggan_id': 25,
                      'teknisi_id': 7,
                      'unit_ac_id': 12,
                      'layanan_id': 1,
                      'nama_layanan': 'Cuci AC Standar',
                      'nama_teknisi': 'PakBambang',
                      'lokasi_lat': 1.1189,
                      'lokasi_lng': 104.0041,
                      'alamat_detail': 'Batam Centre Blok C',
                      'jadwal': '2026-11-21 13:00:00',
                      'status': 'selesai',
                      'metode_pembayaran': 'qris',
                      'biaya_utama': 75000,
                      'biaya_tambahan_total': 50000,
                      'biaya_final': 125000,
                    },
                  ],
                }),
                200,
              );
            }
            if (request.method == 'GET' &&
                request.url.path.endsWith('/orders/95/temuan')) {
              return http.Response(
                jsonEncode({'success': true, 'data': []}),
                200,
              );
            }
            if (request.method == 'POST' &&
                request.url.path.endsWith('/orders/95/bayar')) {
              bayarPayload = jsonDecode(request.body) as Map<String, dynamic>;
              return http.Response(
                jsonEncode({
                  'success': true,
                  'message': 'Pembayaran berhasil dikonfirmasi',
                  'data': {
                    'id': 301,
                    'order_id': 95,
                    'jenis': 'utama',
                    'jumlah': 125000,
                    'metode': 'qris',
                    'transaction_id': 'TRX-95001',
                    'status': 'settlement',
                  },
                }),
                200,
              );
            }
            if (request.method == 'POST' &&
                request.url.path.endsWith('/orders/95/rating')) {
              ratingPayload = jsonDecode(request.body) as Map<String, dynamic>;
              return http.Response(
                jsonEncode({
                  'success': true,
                  'message': 'Rating dan ulasan berhasil disimpan',
                  'data': {
                    'id': 401,
                    'order_id': 95,
                    'pelanggan_id': 25,
                    'teknisi_id': 7,
                    'skor': ratingPayload!['skor'],
                    'ulasan': ratingPayload!['ulasan'],
                  },
                }),
                201,
              );
            }
            return http.Response('{}', 404);
          });

          await tester.pumpWidget(
            const MaterialApp(
              home: CustomerActivityScreen(initialTabIndex: 1),
            ),
          );
          await tester.pumpAndSettle();

          // Kartu QRIS & Tombol Konfirmasi Sudah Bayar tampil untuk order berstatus selesai yang belum lunas
          expect(find.text('Scan QRIS AcPair'), findsOneWidget);
          final bayarBtn = find.text('Konfirmasi Sudah Bayar');
          expect(bayarBtn, findsOneWidget);

          await tester.tap(bayarBtn);
          await tester.pumpAndSettle();

          expect(bayarPayload?['metode'], 'qris');
          expect(
            find.text('Lunas (settlement)'),
            findsOneWidget,
          );
          expect(
            find.text('ID Transaksi: TRX-95001'),
            findsOneWidget,
          );

          // Setelah lunas, tombol bayar tidak lagi tampil
          expect(find.text('Konfirmasi Sudah Bayar'), findsNothing);
          expect(find.text('Bayar Sekarang (QRIS)'), findsNothing);

          // Setelah lunas, form Beri Rating & Ulasan tampil
          expect(find.text('Beri Rating & Ulasan'), findsOneWidget);

          // Pilih bintang 4 dan ketik ulasan
          await tester.tap(find.byKey(const ValueKey('rating_star_95_4')));
          await tester.pump();
          await tester.enterText(
            find.byType(TextField),
            'Teknisi ramah dan AC dingin kembali',
          );
          await tester.tap(find.text('Kirim Rating & Ulasan'));
          await tester.pumpAndSettle();

          expect(ratingPayload?['pelanggan_id'], 25);
          expect(ratingPayload?['teknisi_id'], 7);
          expect(ratingPayload?['skor'], 4);
          expect(
            ratingPayload?['ulasan'],
            'Teknisi ramah dan AC dingin kembali',
          );

          // SnackBar terima kasih tampil & tombol rating disembunyikan
          expect(
            find.text('Terima kasih atas rating dan ulasan Anda!'),
            findsOneWidget,
          );
          expect(find.text('Kirim Rating & Ulasan'), findsNothing);
          expect(
            find.text('Rating & Ulasan Telah Dikirim (4/5 ★)'),
            findsOneWidget,
          );
        },
      );
    },
  );

  group(
    '6. Status Pencarian & Penyebaran Teknisi Terdekat (No. 16)',
    () {
      testWidgets(
        'Menampilkan status broadcast teknisi terdekat saat menunggu_teknisi & aman jika data kosong/koordinat belum lengkap',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(440, 1000);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          SharedPreferences.setMockInitialValues({
            'token': 'tok-broadcast',
            'user_id': '30',
          });

          ApiService.client = MockClient((request) async {
            if (request.method == 'GET' &&
                request.url.path.endsWith('/pelanggan/30/orders')) {
              return http.Response(
                jsonEncode({
                  'success': true,
                  'data': [
                    {
                      'id': 101,
                      'pelanggan_id': 30,
                      'teknisi_id': null,
                      'layanan_id': 1,
                      'nama_layanan': 'Cuci AC Standar',
                      'lokasi_lat': 1.1189,
                      'lokasi_lng': 104.0041,
                      'alamat_detail': 'Komplek Bumi Indah Blok A, Batam',
                      'jadwal': '2026-12-05 15:00:00',
                      'status': 'menunggu_teknisi',
                      'biaya_utama': 75000,
                      'biaya_tambahan_total': 0,
                      'biaya_final': 75000,
                      'broadcast_info': {
                        'radius_km': 10,
                        'jumlah_teknisi_siaga': 3,
                        'jarak_terdekat_km': 1.8,
                        'estimasi_eta': '±7 mnt',
                        'status_pencarian':
                            'Menyebarkan pesanan ke 3 teknisi siaga dalam radius 10 km (terdekat 1.8 km, ±7 mnt).',
                        'teknisi_terdekat': [
                          {
                            'id': 5,
                            'nama': 'Teknisi Andi',
                            'jarak_km': 1.8,
                            'estimasi_eta': '±7 mnt',
                          },
                        ],
                      },
                    },
                    {
                      'id': 102,
                      'pelanggan_id': 30,
                      'teknisi_id': null,
                      'layanan_id': 2,
                      'nama_layanan': 'Isi Freon R32',
                      'lokasi_lat': 0,
                      'lokasi_lng': 0,
                      'alamat_detail': 'Jl. Tanpa Koordinat, Batam',
                      'jadwal': '2026-12-05 16:00:00',
                      'status': 'menunggu_teknisi',
                      'biaya_utama': 150000,
                      'biaya_tambahan_total': 0,
                      'biaya_final': 150000,
                      'broadcast_info': null,
                      'teknisi_terdekat': [],
                    },
                  ],
                }),
                200,
              );
            }
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          });

          await tester.pumpWidget(
            const MaterialApp(home: CustomerActivityScreen()),
          );
          await tester.pumpAndSettle();

          // Order 101: menampilkan info teknisi siaga & jarak terdekat
          expect(
            find.text(
              'Mencari teknisi terdekat • 3 siaga (terdekat 1.8 km, ±7 mnt)',
            ),
            findsOneWidget,
          );

          // Order 102: fallback aman tanpa error saat data broadcast kosong & koordinat (0, 0)
          expect(
            find.text('Mencari teknisi online terdekat (radius 10 km)'),
            findsOneWidget,
          );

          // Buka detail Order 101 -> menampilkan status pencarian & teknisi terdekat
          await tester.tap(find.text('#ORD-101'));
          await tester.pumpAndSettle();
          expect(
            find.text(
              'Menyebarkan pesanan ke 3 teknisi siaga dalam radius 10 km (terdekat 1.8 km, ±7 mnt). (Terdekat: Teknisi Andi)',
            ),
            findsOneWidget,
          );
          await tester.tap(find.text('Tutup'));
          await tester.pumpAndSettle();

          // Buka detail Order 102 -> koordinat (0,0) tampil aman sebagai 'Belum tersedia'
          await tester.tap(find.text('#ORD-102'));
          await tester.pumpAndSettle();
          expect(find.text('Belum tersedia'), findsOneWidget);
        },
      );
    },
  );

  group(
    '7. Pemisahan Tab Dalam Proses vs Riwayat Berdasarkan Status Pembayaran',
    () {
      testWidgets(
        'Pesanan selesai yang belum lunas tampil di tab Dalam Proses & badge terhitung, sedangkan selesai lunas & dibatalkan tampil di tab Riwayat',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(440, 1000);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          SharedPreferences.setMockInitialValues({
            'token': 'tok-split-tab',
            'user_id': '35',
          });

          ApiService.client = MockClient((request) async {
            if (request.method == 'GET' &&
                request.url.path.endsWith('/pelanggan/35/orders')) {
              return http.Response(
                jsonEncode({
                  'success': true,
                  'data': [
                    {
                      'id': 19,
                      'pelanggan_id': 35,
                      'teknisi_id': 5,
                      'layanan_id': 1,
                      'nama_layanan': 'Cuci AC Standar',
                      'nama_teknisi': 'Teknisi Budi',
                      'lokasi_lat': 1.1189,
                      'lokasi_lng': 104.0041,
                      'alamat_detail': 'Batam Centre',
                      'jadwal': '2026-12-07 10:00:00',
                      'status': 'selesai',
                      'status_pembayaran': 'belum_lunas',
                      'biaya_utama': 75000,
                      'biaya_tambahan_total': 0,
                      'biaya_final': 75000,
                    },
                    {
                      'id': 20,
                      'pelanggan_id': 35,
                      'teknisi_id': null,
                      'layanan_id': 2,
                      'nama_layanan': 'Isi Freon R32',
                      'lokasi_lat': 1.1189,
                      'lokasi_lng': 104.0041,
                      'alamat_detail': 'Nagoya, Batam',
                      'jadwal': '2026-12-07 11:00:00',
                      'status': 'menunggu_teknisi',
                      'biaya_utama': 150000,
                      'biaya_tambahan_total': 0,
                      'biaya_final': 150000,
                    },
                    {
                      'id': 21,
                      'pelanggan_id': 35,
                      'teknisi_id': 6,
                      'layanan_id': 1,
                      'nama_layanan': 'Perbaikan AC',
                      'nama_teknisi': 'Teknisi Roni',
                      'lokasi_lat': 1.1189,
                      'lokasi_lng': 104.0041,
                      'alamat_detail': 'Batu Aji, Batam',
                      'jadwal': '2026-12-06 09:00:00',
                      'status': 'selesai',
                      'status_pembayaran': 'settlement',
                      'biaya_utama': 100000,
                      'biaya_tambahan_total': 0,
                      'biaya_final': 100000,
                    },
                    {
                      'id': 22,
                      'pelanggan_id': 35,
                      'teknisi_id': null,
                      'layanan_id': 1,
                      'nama_layanan': 'Bongkar Pasang AC',
                      'lokasi_lat': 1.1189,
                      'lokasi_lng': 104.0041,
                      'alamat_detail': 'Sekupang, Batam',
                      'jadwal': '2026-12-05 09:00:00',
                      'status': 'dibatalkan',
                      'biaya_utama': 200000,
                      'biaya_tambahan_total': 0,
                      'biaya_final': 200000,
                    },
                  ],
                }),
                200,
              );
            }
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          });

          await tester.pumpWidget(
            const MaterialApp(home: CustomerActivityScreen()),
          );
          await tester.pumpAndSettle();

          // Tab default: Dalam Proses (berisi #ORD-19 selesai belum lunas + #ORD-20 menunggu_teknisi)
          expect(find.text('#ORD-19'), findsOneWidget);
          expect(find.text('#ORD-20'), findsOneWidget);
          expect(find.text('#ORD-21'), findsNothing);
          expect(find.text('#ORD-22'), findsNothing);

          // Badge count pada tab Dalam Proses = 2, Riwayat = 2
          expect(find.text('2'), findsNWidgets(2));

          // Pindah ke tab Riwayat -> hanya tampil #ORD-21 (selesai lunas) & #ORD-22 (dibatalkan)
          await tester.tap(find.text('Riwayat'));
          await tester.pumpAndSettle();

          expect(find.text('#ORD-21'), findsOneWidget);
          expect(find.text('#ORD-22'), findsOneWidget);
          expect(find.text('#ORD-19'), findsNothing);
          expect(find.text('#ORD-20'), findsNothing);
        },
      );
    },
  );

  group(
    '8. Peta Pelacakan Real-Time pada Detail Pesanan menuju_lokasi (No. 17)',
    () {
      testWidgets(
        'Menampilkan peta pelacakan, marker teknisi & pelanggan, jarak/ETA, serta mempertahankan posisi terakhir saat gagal refresh',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(440, 1000);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          SharedPreferences.setMockInitialValues({
            'token': 'tok-tracking',
            'user_id': '40',
          });

          int trackingCalls = 0;

          ApiService.client = MockClient((request) async {
            if (request.method == 'GET' &&
                request.url.path.endsWith('/pelanggan/40/orders')) {
              return http.Response(
                jsonEncode({
                  'success': true,
                  'data': [
                    {
                      'id': 77,
                      'pelanggan_id': 40,
                      'teknisi_id': 8,
                      'layanan_id': 1,
                      'nama_layanan': 'Cuci AC Standar',
                      'nama_teknisi': 'Pak Joko',
                      'lokasi_lat': 1.1189,
                      'lokasi_lng': 104.0041,
                      'alamat_detail': 'Jl. Raja Ali Haji, Batam',
                      'jadwal': '2026-12-07 19:00:00',
                      'status': 'menuju_lokasi',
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
            if (request.method == 'GET' &&
                request.url.path.endsWith('/orders/77/tracking')) {
              trackingCalls++;
              if (trackingCalls == 1) {
                return http.Response(
                  jsonEncode({
                    'success': true,
                    'data': {
                      'order_id': 77,
                      'status': 'menuju_lokasi',
                      'teknisi_lat': 1.1250,
                      'teknisi_lng': 104.0120,
                      'pelanggan_lat': 1.1189,
                      'pelanggan_lng': 104.0041,
                      'jarak_km': 1.1,
                      'estimasi_eta': '±5 mnt',
                      'updated_at': '2026-12-07 18:45:00',
                    },
                  }),
                  200,
                );
              }
              // Simulasi pembaruan berkala gagal -> posisi terakhir tetap dipertahankan
              return http.Response(
                jsonEncode({'success': false, 'message': 'Server sibuk'}),
                500,
              );
            }
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          });

          await tester.pumpWidget(
            const MaterialApp(home: CustomerActivityScreen()),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('#ORD-77'));
          await tester.pumpAndSettle();

          // Peta pelacakan dan info jarak/ETA tampil
          expect(find.text('Pelacakan Lokasi Teknisi'), findsOneWidget);
          expect(find.byType(FlutterMap), findsOneWidget);
          expect(find.text('1.1 km • ±5 mnt'), findsOneWidget);
          expect(find.textContaining('18:45:00 WIB'), findsOneWidget);
          expect(find.byIcon(Icons.two_wheeler_rounded), findsOneWidget);
          expect(find.byIcon(Icons.home_rounded), findsOneWidget);

          // Seluruh informasi detail pesanan yang sudah ada tetap dipertahankan
          expect(find.text('Detail Pesanan #ORD-77'), findsOneWidget);
          expect(find.text('Layanan'), findsOneWidget);
          expect(find.text('Teknisi'), findsOneWidget);
          expect(find.text('Pak Joko'), findsOneWidget);
          expect(find.text('Alamat Pengerjaan'), findsOneWidget);
          expect(find.text('Total Biaya'), findsWidgets);
          expect(find.text('Tutup'), findsOneWidget);

          // Simulasi timer polling berikutnya (6 detik) yang gagal -> tidak crash & tetap tampil posisi terakhir
          await tester.pump(const Duration(seconds: 6));
          await tester.pump();
          expect(trackingCalls, greaterThanOrEqualTo(2));
          expect(find.byType(FlutterMap), findsOneWidget);
          expect(
            find.textContaining('Posisi terakhir: 18:45:00 WIB'),
            findsOneWidget,
          );

          // Tutup modal agar timer dibersihkan dengan aman
          await tester.ensureVisible(find.text('Tutup'));
          await tester.tap(find.text('Tutup'));
          await tester.pumpAndSettle();
        },
      );
    },
  );
}
