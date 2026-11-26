import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acpair_pelanggan/models/notification_model.dart';
import 'package:acpair_pelanggan/screens/home/widgets/home_top_bar.dart';
import 'package:acpair_pelanggan/screens/home/widgets/notifications_sheet.dart';
import 'package:acpair_pelanggan/screens/home/customer_home_screen.dart';
import 'package:acpair_pelanggan/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final dummyNotifications = [
    NotificationModel.fromJson({
      'id': 1,
      'judul': 'Pesanan Diterima',
      'pesan': 'Teknisi Budi Pratama telah ditugaskan ke lokasi Anda.',
      'tipe': 'order',
      'order_id': 101,
      'waktu': '2026-11-26 14:30:00',
    }),
    NotificationModel.fromJson({
      'id': 2,
      'judul': 'Promo Cuci AC',
      'pesan': 'Dapatkan diskon 20% untuk pembersihan AC kedua.',
      'tipe': 'promo',
      'order_id': null,
      'waktu': '2026-11-25 10:00:00',
    }),
  ];

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'token': 'mock-token-abc',
      'user_id': '42',
      'user_nama': 'Dwiki Pelanggan',
      'user_no_telepon': '081234567890',
      'user_role': 'pelanggan',
    });
  });

  tearDown(() {
    ApiService.client = http.Client();
  });

  group('NotificationModel tests', () {
    test('parses json correctly with order_id and time', () {
      final model = NotificationModel.fromJson({
        'id': 5,
        'judul': 'Pembayaran Berhasil',
        'pesan': 'Tagihan servis AC #88 telah lunas.',
        'tipe': 'payment',
        'order_id': '88',
        'waktu': '2026-11-26 12:00:00',
      });

      expect(model.id, 5);
      expect(model.judul, 'Pembayaran Berhasil');
      expect(model.pesan, 'Tagihan servis AC #88 telah lunas.');
      expect(model.tipe, 'payment');
      expect(model.orderId, 88);
      expect(model.displayWaktu.isNotEmpty, isTrue);
    });

    test('handles empty or missing optional fields gracefully', () {
      final model = NotificationModel.fromJson({
        'id': 10,
        'pesan': 'Halo',
      });

      expect(model.id, 10);
      expect(model.judul, 'Notifikasi');
      expect(model.pesan, 'Halo');
      expect(model.orderId, isNull);
      expect(model.displayWaktu, '-');
    });
  });

  group('ApiService.getNotifications tests', () {
    test('sends role and user_id query parameters and parses result', () async {
      String? requestedUrl;
      ApiService.client = MockClient((request) async {
        requestedUrl = request.url.toString();
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 1,
                'judul': 'Teknisi Sedang Menuju Lokasi',
                'pesan': 'Teknisi sedang dalam perjalanan.',
                'tipe': 'order',
                'order_id': 99,
                'waktu': '2026-11-26 16:00:00',
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final result = await ApiService.getNotifications();

      expect(requestedUrl, contains('role=pelanggan'));
      expect(requestedUrl, contains('user_id=42'));
      expect(result.length, 1);
      expect(result.first.id, 1);
      expect(result.first.judul, 'Teknisi Sedang Menuju Lokasi');
      expect(result.first.orderId, 99);
    });

    test('stores and reads read_notification_ids_<role>_<userId> in SharedPreferences',
        () async {
      final key = ApiService.readNotificationsKey('pelanggan', '42');
      expect(key, 'read_notification_ids_pelanggan_42');

      // Awalnya kosong
      var readIds = await ApiService.getReadNotificationIds(
        role: 'pelanggan',
        userId: '42',
      );
      expect(readIds.isEmpty, isTrue);

      // Tandai notifikasi #1 dan #2 sebagai sudah dibaca
      await ApiService.markNotificationsAsRead([1, 2],
          role: 'pelanggan', userId: '42');

      readIds = await ApiService.getReadNotificationIds(
        role: 'pelanggan',
        userId: '42',
      );
      expect(readIds, containsAll([1, 2]));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('read_notification_ids_pelanggan_42'),
          containsAll(['1', '2']));

      // Hitung unread count
      final unreadCount = await ApiService.getUnreadNotificationCount(
        dummyNotifications,
        role: 'pelanggan',
        userId: '42',
      );
      // dummyNotifications memiliki id 1 dan 2 -> keduanya sudah dibaca -> unread = 0
      expect(unreadCount, 0);
    });
  });

  group('HomeTopBar notification badge tests', () {
    testWidgets('shows no badge when notificationCount is 0', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: HomeTopBar(
              notificationCount: 0,
            ),
          ),
        ),
      );

      // Icon lonceng tetap ada
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
      // Angka badge tidak boleh ada
      expect(find.text('0'), findsNothing);
    });

    testWidgets('shows badge with count when notificationCount > 0',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: HomeTopBar(
              notificationCount: 3,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('shows 99+ when notificationCount > 99', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: HomeTopBar(
              notificationCount: 120,
            ),
          ),
        ),
      );

      expect(find.text('99+'), findsOneWidget);
    });
  });

  group('NotificationsSheet widget tests', () {
    testWidgets('renders list with judul, pesan, waktu, and order button',
        (tester) async {
      NotificationModel? tappedNotif;
      var refreshCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NotificationsSheet(
              notifications: dummyNotifications,
              onRefresh: () async {
                refreshCalled = true;
              },
              onNotificationTap: (notif) => tappedNotif = notif,
            ),
          ),
        ),
      );

      expect(find.text('Notifikasi'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      // Judul & pesan item 1
      expect(find.text('Pesanan Diterima'), findsOneWidget);
      expect(
        find.text('Teknisi Budi Pratama telah ditugaskan ke lokasi Anda.'),
        findsOneWidget,
      );
      // Tombol Lihat Pesanan #101
      expect(find.text('Lihat Pesanan #101'), findsOneWidget);

      // Judul item 2
      expect(find.text('Promo Cuci AC'), findsOneWidget);

      // Tap pada item dengan order_id
      await tester.tap(find.text('Lihat Pesanan #101'));
      await tester.pumpAndSettle();

      expect(tappedNotif, isNotNull);
      expect(tappedNotif!.orderId, 101);
    });

    testWidgets('renders clean empty state when list is empty', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: NotificationsSheet(
              notifications: [],
            ),
          ),
        ),
      );

      expect(find.text('Belum Ada Notifikasi'), findsOneWidget);
      expect(
        find.text(
          'Pemberitahuan status pesanan, temuan servis, dan info pembayaran akan muncul di sini.',
        ),
        findsOneWidget,
      );
    });
  });

  group('CustomerHomeScreen notification integration', () {
    testWidgets(
        'fetches notifications on start and opens NotificationsSheet on tap',
        (tester) async {
      ApiService.client = MockClient((request) async {
        final path = request.url.path;
        if (path.contains('/notifications')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 1,
                  'judul': 'Pesanan Diterima',
                  'pesan': 'Teknisi telah ditugaskan.',
                  'tipe': 'order',
                  'order_id': 55,
                  'waktu': '2026-11-26 15:00:00',
                }
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.contains('/layanan')) {
          return http.Response(
            jsonEncode({'success': true, 'data': []}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('{"success": true}', 200);
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: CustomerHomeScreen(),
        ),
      );

      await tester.pumpAndSettle();

      // Badge '1' tampil pada HomeTopBar
      expect(find.text('1'), findsOneWidget);

      // Tekan tombol lonceng notifikasi
      final bellButton = find.byIcon(Icons.notifications_none_rounded);
      expect(bellButton, findsOneWidget);
      await tester.tap(bellButton, warnIfMissed: false);
      await tester.pumpAndSettle();

      // Modal bottom-sheet notifikasi terbuka
      expect(find.text('Notifikasi'), findsOneWidget);
      expect(find.text('Pesanan Diterima'), findsOneWidget);
      expect(find.text('Teknisi telah ditugaskan.'), findsOneWidget);
      expect(find.text('Lihat Pesanan #55'), findsOneWidget);

      // Verifikasi ID disimpan ke SharedPreferences read_notification_ids_pelanggan_42
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getStringList('read_notification_ids_pelanggan_42'),
        contains('1'),
      );

      // Tutup modal bottom sheet
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Badge pada HomeTopBar sudah hilang (unreadCount == 0)
      expect(find.text('1'), findsNothing);
    });
  });
}
