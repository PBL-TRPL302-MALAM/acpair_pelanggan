import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acpair_pelanggan/models/qris_payment_model.dart';
import 'package:acpair_pelanggan/models/order_booking_model.dart';
import 'package:acpair_pelanggan/screens/payment/qris_payment_screen.dart';
import 'package:acpair_pelanggan/screens/order/steps/order_step3_summary_view.dart';
import 'package:acpair_pelanggan/services/api_service.dart';

void main() {
  late http.Client originalClient;

  setUp(() {
    originalClient = ApiService.client;
    SharedPreferences.setMockInitialValues({});
    ApiService.client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'qris_url': 'https://acpair.up.railway.app/storage/qris.png',
            'updated_at': '2026-12-21T16:00:00Z',
          },
        }),
        200,
      );
    });
  });

  tearDown(() {
    ApiService.client = originalClient;
  });

  group('Halaman Pembayaran QRIS & Integrasi Midtrans Core API', () {
    testWidgets('1. Tampilan Layar QRIS: Informasi Merchant, Timer, dan Tombol',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final paymentData = QrisPaymentModel(
        orderId: 'KT-88421',
        grossAmount: 135000,
        formattedAmount: 'Rp 135.000',
        merchantName: 'FUMI STORE',
        merchantLocation: 'BOTANIA GARDEN BLOK A8 NO.05',
        nmid: 'ID1025427509894',
        expiryTime: DateTime.now().add(const Duration(minutes: 15)),
        customerRating: 5,
        tipAmount: 0,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: QrisPaymentScreen(paymentData: paymentData),
        ),
      );
      await tester.pumpAndSettle();

      // Memastikan elemen header & merchant
      expect(find.text('QRIS'), findsWidgets);
      expect(find.text('FUMI STORE'), findsOneWidget);
      expect(find.text('BOTANIA GARDEN BLOK A8 NO.05'), findsOneWidget);
      expect(find.text('NMID: ID1025427509894'), findsOneWidget);

      // Memastikan info tagihan & timer
      expect(find.text('Tagihan QRIS: Rp 135.000'), findsOneWidget);
      expect(find.textContaining('Selesaikan dalam:'), findsOneWidget);

      // Memastikan tombol Bagikan & Saya Sudah Bayar
      expect(find.text('Bagikan'), findsOneWidget);
      expect(find.text('Saya Sudah Bayar'), findsOneWidget);

      // Uji tombol unduh dan bagikan
      await tester.tap(find.byIcon(Icons.file_download_outlined));
      await tester.pump();
      expect(find.textContaining('berhasil disimpan ke Galeri Foto'), findsOneWidget);

      await tester.tap(find.text('Bagikan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Tautan pembayaran QRIS berhasil disalin'), findsOneWidget);
    });

    testWidgets('2. Interaktivitas Panduan Pembayaran QRIS & Konfirmasi Pembayaran',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      bool paymentSuccessTriggered = false;

      final paymentData = QrisPaymentModel(
        orderId: 'KT-88421',
        grossAmount: 155000,
        formattedAmount: 'Rp 155.000',
        customerRating: 5,
        tipAmount: 20000,
        expiryTime: DateTime.now().add(const Duration(minutes: 15)),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: QrisPaymentScreen(
            paymentData: paymentData,
            onPaymentSuccess: () {
              paymentSuccessTriggered = true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Buka Panduan QRIS
      await tester.tap(find.byIcon(Icons.help_outline_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Panduan Pembayaran QRIS'), findsOneWidget);
      expect(find.text('Buka Aplikasi E-Wallet / Mobile Banking'), findsOneWidget);

      // Tutup sheet panduan
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();

      // Tekan tombol Saya Sudah Bayar
      await tester.tap(find.text('Saya Sudah Bayar'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      // Dialog sukses settlement
      expect(find.text('Pembayaran Berhasil!'), findsOneWidget);
      expect(find.text('Tagihan QRIS Rp 155.000 telah terverifikasi lunas melalui Midtrans.'), findsOneWidget);
      expect(find.text('#KT-88421'), findsOneWidget);
      expect(find.text('QRIS Dinamis'), findsOneWidget);
      expect(find.text('5.0 ★'), findsOneWidget);
      expect(find.text('Rp 20000'), findsOneWidget);

      // Tutup dialog sukses
      await tester.tap(find.text('Selesai & Tutup'));
      await tester.pumpAndSettle();

      expect(paymentSuccessTriggered, isTrue);
    });

    testWidgets('3. Rincian Pemesanan Step 3: Metode Pembayaran QRIS Dinamis Aktif',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final bookingState = OrderBookingState();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrderStep3SummaryView(
              state: bookingState,
              onStateChanged: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Memastikan metode pembayaran di step 3 adalah QRIS
      expect(find.text('Metode Pembayaran'), findsOneWidget);
      expect(find.text('Bebas Biaya Admin'), findsOneWidget);
      expect(find.text('QRIS (Bebas Biaya Admin)'), findsOneWidget);
      expect(
        find.text('Scan via GoPay, OVO, Dana, BCA, Livin & semua bank saat selesai'),
        findsOneWidget,
      );
    });

    testWidgets('4. QRIS Dinamis: Memuat dari /api/settings/qris dengan query versi updated_at',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      final originalClient = ApiService.client;
      addTearDown(() {
        ApiService.client = originalClient;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      final completer = Completer<http.Response>();
      Uri? requestedUri;

      ApiService.client = MockClient((request) async {
        requestedUri = request.url;
        return completer.future;
      });

      final paymentData = QrisPaymentModel(
        orderId: 'KT-90001',
        grossAmount: 100000,
        formattedAmount: 'Rp 100.000',
        expiryTime: DateTime.now().add(const Duration(minutes: 15)),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: QrisPaymentScreen(paymentData: paymentData),
        ),
      );

      // Saat masih menunggu respons, tampilan loading harus muncul
      await tester.pump();
      expect(find.text('Memuat QRIS...'), findsOneWidget);

      // Selesaikan respons dengan qris_url & updated_at
      completer.complete(
        http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'qris_url': 'https://acpair.up.railway.app/storage/qris/merchant.png',
              'updated_at': '2026-12-21T16:00:00Z',
            },
          }),
          200,
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(requestedUri?.path, '/api/settings/qris');
      final imageFinder = find.byType(Image);
      expect(imageFinder, findsOneWidget);
      final imageWidget = tester.widget<Image>(imageFinder);
      final networkImage = imageWidget.image as NetworkImage;
      expect(
        networkImage.url,
        'https://acpair.up.railway.app/storage/qris/merchant.png?v=2026-12-21T16%3A00%3A00Z',
      );
    });

    testWidgets('5. QRIS Dinamis: Fallback pesan rapi jika qris_url null',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      final originalClient = ApiService.client;
      addTearDown(() {
        ApiService.client = originalClient;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      ApiService.client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'qris_url': null,
              'updated_at': null,
            },
          }),
          200,
        );
      });

      final paymentData = QrisPaymentModel(
        orderId: 'KT-90002',
        grossAmount: 100000,
        formattedAmount: 'Rp 100.000',
        expiryTime: DateTime.now().add(const Duration(minutes: 15)),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: QrisPaymentScreen(paymentData: paymentData),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('QRIS belum tersedia, silakan hubungi admin'),
        findsOneWidget,
      );
      expect(find.text('Muat Ulang'), findsOneWidget);
    });

    testWidgets('6. HTTP 422 pada konfirmasi pembayaran menampilkan dialog pesan jelas',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      final originalClient = ApiService.client;
      addTearDown(() {
        ApiService.client = originalClient;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({'token': 'test-token'});
      ApiService.client = MockClient((request) async {
        if (request.url.path.endsWith('/settings/qris')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'qris_url': 'https://acpair.up.railway.app/storage/qris.png',
                'updated_at': '2026-12-21T16:00:00Z',
              },
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/orders/99/bayar')) {
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'Pesanan sudah dibayar sebelumnya.',
            }),
            422,
          );
        }
        return http.Response('{}', 404);
      });

      final paymentData = QrisPaymentModel(
        orderId: '99',
        grossAmount: 150000,
        formattedAmount: 'Rp 150.000',
        expiryTime: DateTime.now().add(const Duration(minutes: 15)),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: QrisPaymentScreen(
            paymentData: paymentData,
            apiOrderId: 99,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Saya Sudah Bayar'));
      await tester.pumpAndSettle();

      expect(find.text('Pembayaran Tidak Dapat Diproses'), findsOneWidget);
      expect(find.text('Pesanan sudah dibayar sebelumnya.'), findsOneWidget);
    });
  });
}
