import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acpair_pelanggan/models/customer_order_model.dart';
import 'package:acpair_pelanggan/screens/activity/customer_activity_screen.dart';
import 'package:acpair_pelanggan/services/api_service.dart';
import 'package:acpair_pelanggan/services/qris_image_saver.dart';

void main() {
  late http.Client originalClient;

  setUp(() {
    originalClient = ApiService.client;
    QrisImageSaver.debugSaveHandler = null;
  });

  tearDown(() {
    ApiService.client = originalClient;
    QrisImageSaver.debugSaveHandler = null;
  });

  CustomerOrderModel makeOrder() {
    return const CustomerOrderModel(
      id: 27,
      pelangganId: 10,
      teknisiId: 3,
      layananId: 1,
      namaLayanan: 'Cuci AC Standar',
      namaTeknisi: 'Pak Budi',
      lokasiLat: 1.1189,
      lokasiLng: 104.0041,
      alamatDetail: 'Batam Center',
      jadwal: '2026-12-18 14:00:00',
      status: 'selesai',
      biayaUtama: 95000,
      biayaTambahanTotal: 0,
      biayaFinal: 95000,
    );
  }

  testWidgets('QrisOrderExportCard menampilkan kode order, nominal, QRIS, dan footer',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QrisOrderExportCard(
            order: makeOrder(),
            qrisUrl: 'https://acpair.up.railway.app/storage/qris.png?v=123',
          ),
        ),
      ),
    );

    expect(find.text('#ORD-27'), findsOneWidget);
    expect(find.text('Rp 95.000'), findsOneWidget);
    expect(
      find.text('Input nominal manual saat bayar • Konfirmasi oleh teknisi'),
      findsOneWidget,
    );
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.contain);
  });

  testWidgets('Tombol Simpan QRIS menangkap RepaintBoundary dan menampilkan SnackBar sukses',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(440, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({
      'token': 'tok-qris',
      'user_id': '10',
    });

    ApiService.client = MockClient((request) async {
      if (request.url.path.endsWith('/pelanggan/10/orders')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 27,
                'pelanggan_id': 10,
                'teknisi_id': 3,
                'layanan_id': 1,
                'nama_layanan': 'Cuci AC Standar',
                'nama_teknisi': 'Pak Budi',
                'lokasi_lat': 1.1189,
                'lokasi_lng': 104.0041,
                'alamat_detail': 'Batam Center',
                'jadwal': '2026-12-18 14:00:00',
                'status': 'selesai',
                'metode_pembayaran': 'qris',
                'biaya_utama': 95000,
                'biaya_tambahan_total': 0,
                'biaya_final': 95000,
              },
            ],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/orders/27/temuan')) {
        return http.Response(jsonEncode({'success': true, 'data': []}), 200);
      }
      return http.Response('{}', 404);
    });

    Uint8List? savedBytes;
    String? savedFileName;
    QrisImageSaver.debugSaveHandler = (bytes, fileName) async {
      savedBytes = bytes;
      savedFileName = fileName;
      return const QrisSaveResult(
        success: true,
        message: 'Gambar QRIS berhasil disimpan ke galeri perangkat.',
      );
    };

    await tester.pumpWidget(
      const MaterialApp(
        home: CustomerActivityScreen(initialTabIndex: 0),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Simpan QRIS'), findsOneWidget);
    expect(find.text('Muat Ulang Status Pembayaran'), findsOneWidget);

    await tester.tap(find.text('Simpan QRIS'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();

    expect(savedBytes, isNotNull);
    expect(savedBytes!.isNotEmpty, isTrue);
    expect(savedFileName, startsWith('QRIS_ORD-27_'));
    expect(savedFileName, endsWith('.png'));
    expect(
      find.text('Gambar QRIS berhasil disimpan ke galeri perangkat.'),
      findsOneWidget,
    );
  });
}
