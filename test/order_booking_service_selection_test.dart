import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acpair_pelanggan/models/layanan_model.dart';
import 'package:acpair_pelanggan/screens/home/widgets/service_grid_section.dart';
import 'package:acpair_pelanggan/screens/order/order_booking_wizard_screen.dart';
import 'package:acpair_pelanggan/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final dummyServices = [
    const LayananModel(
      id: 1,
      nama: 'Cuci AC Standar',
      harga: 75000,
      deskripsi: 'Pembersihan unit indoor dan outdoor',
    ),
    const LayananModel(
      id: 2,
      nama: 'Cek & Perbaikan Kerusakan AC',
      harga: 120000,
      deskripsi: 'Pengecekan kelistrikan dan perbaikan kebocoran',
    ),
    const LayananModel(
      id: 3,
      nama: 'Bongkar Pasang AC',
      harga: 250000,
      deskripsi: 'Pemindahan dan pemasangan kembali unit AC',
    ),
    const LayananModel(
      id: 4,
      nama: 'Tambah Freon R32/R410',
      harga: 150000,
      deskripsi: 'Pengisian tekanan freon sesuai standar pabrikan',
    ),
    const LayananModel(
      id: 5,
      nama: 'Perawatan Berkala Korporat',
      harga: 500000,
      deskripsi: 'Paket maintenance multi-unit AC kantor',
    ),
    const LayananModel(
      id: 6,
      nama: 'Overhaul Cleaning Total',
      harga: 350000,
      deskripsi: 'Pembersihan mendalam turun unit indoor',
    ),
  ];

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'token': 'tok-abc',
      'user_id': '10',
      'user_nama': 'Dwiki',
      'user_no_telepon': '081266167086',
    });

    ApiService.client = MockClient((request) async {
      if (request.url.path.endsWith('/layanan')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': dummyServices
                .map((s) => {
                      'id': s.id,
                      'nama_layanan': s.nama,
                      'harga': s.harga,
                      'deskripsi': s.deskripsi,
                    })
                .toList(),
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path.contains('/unit-ac')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 101,
                'pelanggan_id': 10,
                'jenis_ac': 'Split Wall',
                'merek': 'Daikin',
                'kapasitas_pk': '1 PK',
                'catatan': 'Kamar Utama',
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{"success": false}', 404);
    });
  });

  group('Service Selection & Home Grid Limits', () {
    testWidgets(
        'ServiceGridSection menampilkan maksimal 4 layanan sejajar dengan label ringkas 1-2 kata',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceGridSection(
              layananList: dummyServices,
            ),
          ),
        ),
      );

      // 4 layanan pertama harus tampil dengan label singkat
      expect(find.text('Cuci AC'), findsOneWidget);
      expect(find.text('Perbaikan AC'), findsOneWidget);
      expect(find.text('Bongkar Pasang'), findsOneWidget);
      expect(find.text('Tambah Freon'), findsOneWidget);

      // Layanan ke-5 dan ke-6 tidak boleh tampil di baris Beranda
      expect(find.text('Perawatan AC'), findsNothing);
      expect(find.text('Overhaul AC'), findsNothing);

      // Verifikasi tata letak menggunakan Row
      expect(find.byType(Row), findsWidgets);
    });

    testWidgets(
        'OrderBookingWizardScreen otomatis memilih layanan yang dikirim dan memperbarui Total Biaya',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Kirim layanan ke-2: "Cek & Perbaikan Kerusakan AC" (Rp 120.000)
      await tester.pumpWidget(
        MaterialApp(
          home: OrderBookingWizardScreen(
            initialServiceId: 2,
            initialService: dummyServices[1],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Seluruh 6 layanan tetap tampil di halaman Pesan Servis AC
      expect(find.text('Cuci AC Standar'), findsOneWidget);
      expect(find.text('Cek & Perbaikan Kerusakan AC'), findsOneWidget);
      expect(find.text('Overhaul Cleaning Total'), findsOneWidget);

      // Total Biaya di bottom action bar harus otomatis Rp 120.000
      expect(find.text('Rp 120.000'), findsWidgets);

      // Baris "Cek & Perbaikan Kerusakan AC" harus memiliki radio_button_checked
      final serviceContainer = find.ancestor(
        of: find.text('Cek & Perbaikan Kerusakan AC'),
        matching: find.byType(AnimatedContainer),
      );
      expect(
        find.descendant(
          of: serviceContainer,
          matching: find.byIcon(Icons.radio_button_checked),
        ),
        findsOneWidget,
      );

      // Baris "Cuci AC Standar" harus memiliki radio_button_off
      final cuciContainer = find.ancestor(
        of: find.text('Cuci AC Standar'),
        matching: find.byType(AnimatedContainer),
      );
      expect(
        find.descendant(
          of: cuciContainer,
          matching: find.byIcon(Icons.radio_button_off),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
        'OrderBookingWizardScreen default memilih layanan pertama jika tidak ada initialService',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: OrderBookingWizardScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Default adalah layanan pertama: "Cuci AC Standar" (Rp 75.000)
      expect(find.text('Rp 75.000'), findsWidgets);

      final cuciContainer = find.ancestor(
        of: find.text('Cuci AC Standar'),
        matching: find.byType(AnimatedContainer),
      );
      expect(
        find.descendant(
          of: cuciContainer,
          matching: find.byIcon(Icons.radio_button_checked),
        ),
        findsOneWidget,
      );
    });
  });
}
