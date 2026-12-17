import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acpair_pelanggan/models/customer_order_model.dart';
import 'package:acpair_pelanggan/screens/activity/widgets/order_tracking_map_card.dart';
import 'package:acpair_pelanggan/services/api_service.dart';

void main() {
  late http.Client originalClient;

  setUp(() {
    originalClient = ApiService.client;
    SharedPreferences.setMockInitialValues({'token': 'test-token'});
  });

  tearDown(() {
    ApiService.client = originalClient;
  });

  CustomerOrderModel makeOrder({
    int id = 42,
    double lokasiLat = 1.1200,
    double lokasiLng = 104.0100,
    double? jarakTerdekatKm = 0.5,
    String? estimasiEta = '±5 mnt',
  }) {
    return CustomerOrderModel(
      id: id,
      pelangganId: 1,
      teknisiId: 7,
      layananId: 1,
      namaLayanan: 'Cuci AC Standard',
      namaTeknisi: 'Budi Santoso',
      lokasiLat: lokasiLat,
      lokasiLng: lokasiLng,
      alamatDetail: 'Batam Center',
      jadwal: '2026-12-13 15:30',
      status: 'menuju_lokasi',
      biayaUtama: 85000,
      biayaTambahanTotal: 0,
      biayaFinal: 85000,
      jarakTerdekatKm: jarakTerdekatKm,
      estimasiEta: estimasiEta,
    );
  }

  group('ApiService.getOsrmRoute', () {
    test('memetakan koordinat GeoJSON [lng, lat] menjadi LatLng(lat, lng)', () async {
      Uri? capturedUri;
      ApiService.client = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'code': 'Ok',
            'routes': [
              {
                'distance': 1250.0,
                'duration': 180.0,
                'geometry': {
                  'type': 'LineString',
                  'coordinates': [
                    [104.0041, 1.1189],
                    [104.0065, 1.1195],
                    [104.0100, 1.1200],
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final res = await ApiService.getOsrmRoute(
        originLat: 1.1189,
        originLng: 104.0041,
        destLat: 1.1200,
        destLng: 104.0100,
      );

      expect(capturedUri.toString(), contains('router.project-osrm.org/route/v1/driving/'));
      expect(capturedUri.toString(), contains('104.0041,1.1189;104.01,1.12'));
      expect(capturedUri.toString(), contains('overview=full'));
      expect(capturedUri.toString(), contains('geometries=geojson'));

      expect(res, isNotNull);
      final points = res!['points'] as List<LatLng>;
      expect(points.length, 3);
      expect(points[0].latitude, closeTo(1.1189, 1e-6));
      expect(points[0].longitude, closeTo(104.0041, 1e-6));
      expect(points[2].latitude, closeTo(1.1200, 1e-6));
      expect(points[2].longitude, closeTo(104.0100, 1e-6));
      expect(res['distance_km'], closeTo(1.25, 1e-6));
      expect(res['duration_minutes'], 3);
    });

    test('mengembalikan null jika OSRM gagal atau status non-200', () async {
      ApiService.client = MockClient((request) async {
        return http.Response('Service Unavailable', 503);
      });

      final res = await ApiService.getOsrmRoute(
        originLat: 1.1189,
        originLng: 104.0041,
        destLat: 1.1200,
        destLng: 104.0100,
      );

      expect(res, isNull);
    });
  });

  group('OrderTrackingMapCard', () {
    testWidgets('menggambar polyline OSRM, marker posisi akurat, dan badge jarak/ETA rute',
        (WidgetTester tester) async {
      ApiService.client = MockClient((request) async {
        if (request.url.host.contains('router.project-osrm.org')) {
          return http.Response(
            jsonEncode({
              'code': 'Ok',
              'routes': [
                {
                  'distance': 1400.0,
                  'duration': 240.0,
                  'geometry': {
                    'type': 'LineString',
                    'coordinates': [
                      [104.0041, 1.1189],
                      [104.0070, 1.1192],
                      [104.0100, 1.1200],
                    ],
                  },
                },
              ],
            }),
            200,
          );
        }

        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'order_id': 42,
              'status': 'menuju_lokasi',
              'latitude': 1.1189,
              'longitude': 104.0041,
              'lokasi_lat': 1.1200,
              'lokasi_lng': 104.0100,
              'jarak_km': 0.5,
              'estimasi_eta': '±5 mnt',
              'updated_at': '2026-12-13T15:20:00',
            },
          }),
          200,
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrderTrackingMapCard(
              order: makeOrder(),
              pollInterval: const Duration(hours: 1),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Pelacakan Lokasi Teknisi'), findsOneWidget);
      expect(find.text('1.4 km • ±4 mnt'), findsOneWidget);
      expect(find.textContaining('Pembaruan terakhir:'), findsOneWidget);

      final polylineLayer = tester.widget<PolylineLayer>(find.byType(PolylineLayer));
      expect(polylineLayer.polylines.length, 1);
      final pts = polylineLayer.polylines.first.points;
      expect(pts.length, 3);
      expect(pts[0].latitude, closeTo(1.1189, 1e-6));
      expect(pts[0].longitude, closeTo(104.0041, 1e-6));
      expect(pts[1].latitude, closeTo(1.1192, 1e-6));
      expect(pts[1].longitude, closeTo(104.0070, 1e-6));

      final markerLayer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
      expect(markerLayer.markers.length, 2);
      expect(markerLayer.markers[0].point.latitude, closeTo(1.1200, 1e-6));
      expect(markerLayer.markers[0].point.longitude, closeTo(104.0100, 1e-6));
      expect(markerLayer.markers[1].point.latitude, closeTo(1.1189, 1e-6));
      expect(markerLayer.markers[1].point.longitude, closeTo(104.0041, 1e-6));
    });

    testWidgets('fallback ke garis langsung & jarak/ETA awal saat OSRM gagal',
        (WidgetTester tester) async {
      ApiService.client = MockClient((request) async {
        if (request.url.host.contains('router.project-osrm.org')) {
          return http.Response('error', 500);
        }

        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'order_id': 42,
              'status': 'menuju_lokasi',
              'teknisi_lat': 1.1189,
              'teknisi_lng': 104.0041,
              'pelanggan_lat': 1.1200,
              'pelanggan_lng': 104.0100,
              'jarak_km': 0.1,
              'estimasi_eta': '±3 mnt',
              'updated_at': '2026-12-13T15:20:00',
            },
          }),
          200,
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrderTrackingMapCard(
              order: makeOrder(jarakTerdekatKm: 0.1, estimasiEta: '±3 mnt'),
              pollInterval: const Duration(hours: 1),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('0.1 km • ±3 mnt'), findsOneWidget);

      final polylineLayer = tester.widget<PolylineLayer>(find.byType(PolylineLayer));
      expect(polylineLayer.polylines.length, 1);
      expect(polylineLayer.polylines.first.points.length, 2);
      expect(polylineLayer.polylines.first.points[0].latitude, closeTo(1.1189, 1e-6));
      expect(polylineLayer.polylines.first.points[1].latitude, closeTo(1.1200, 1e-6));
    });

    testWidgets('polling default 30 detik aktif saat diterima/menuju_lokasi dan berhenti saat dikerjakan/selesai',
        (WidgetTester tester) async {
      int trackingCalls = 0;
      String currentServerStatus = 'diterima';

      ApiService.client = MockClient((request) async {
        if (request.url.path.endsWith('/tracking')) {
          trackingCalls++;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'order_id': 42,
                'status': currentServerStatus,
                'teknisi_lat': 1.1189,
                'teknisi_lng': 104.0041,
                'pelanggan_lat': 1.1200,
                'pelanggan_lng': 104.0100,
                'jarak_km': 0.2,
                'estimasi_eta': '±3 mnt',
              },
            }),
            200,
          );
        }
        return http.Response('error', 500);
      });

      final widget = OrderTrackingMapCard(order: makeOrder());
      expect(widget.pollInterval, const Duration(seconds: 30));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: widget),
        ),
      );

      // Panggilan awal saat initState
      await tester.pump();
      expect(trackingCalls, 1);

      // Belum 30 detik -> tidak ada polling tambahan
      await tester.pump(const Duration(seconds: 29));
      expect(trackingCalls, 1);

      // Tepat 30 detik -> polling kedua berjalan, status berubah menjadi dikerjakan
      currentServerStatus = 'dikerjakan';
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(trackingCalls, 2);

      // Setelah status menjadi dikerjakan, polling otomatis berhenti
      await tester.pump(const Duration(seconds: 60));
      expect(trackingCalls, 2);
    });

    testWidgets('tidak menjalankan polling jika status awal dikerjakan atau selesai',
        (WidgetTester tester) async {
      int trackingCalls = 0;
      ApiService.client = MockClient((request) async {
        trackingCalls++;
        return http.Response('{"success": true}', 200);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrderTrackingMapCard(
              order: CustomerOrderModel(
                id: 99,
                pelangganId: 1,
                teknisiId: 7,
                layananId: 1,
                namaLayanan: 'Cuci AC Standard',
                lokasiLat: 1.1200,
                lokasiLng: 104.0100,
                alamatDetail: 'Batam Center',
                jadwal: '2026-12-13 15:30',
                status: 'selesai',
                biayaUtama: 85000,
                biayaTambahanTotal: 0,
                biayaFinal: 85000,
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(seconds: 60));
      expect(trackingCalls, 0);
    });
  });
}
