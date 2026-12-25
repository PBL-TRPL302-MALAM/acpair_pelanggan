import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:acpair_pelanggan/data/order_manager.dart';
import 'package:acpair_pelanggan/models/home_content_models.dart';
import 'package:acpair_pelanggan/models/activity_order_model.dart';
import 'package:acpair_pelanggan/screens/activity/customer_activity_screen.dart';
import 'package:acpair_pelanggan/screens/activity/views/activity_arrived_view.dart';
import 'package:acpair_pelanggan/screens/activity/views/activity_completed_view.dart';
import 'package:acpair_pelanggan/screens/activity/views/activity_en_route_view.dart';
import 'package:acpair_pelanggan/screens/activity/views/activity_in_progress_view.dart';
import 'package:acpair_pelanggan/screens/activity/views/activity_live_tracking_sheet.dart';
import 'package:acpair_pelanggan/screens/activity/widgets/active_order_card.dart';
import 'package:acpair_pelanggan/screens/activity/widgets/activity_empty_state_card.dart';
import 'package:acpair_pelanggan/screens/activity/widgets/history_service_card.dart';
import 'package:acpair_pelanggan/screens/payment/qris_payment_screen.dart';
import 'package:acpair_pelanggan/screens/main_navigation_shell.dart';

void main() {
  setUp(() {
    OrderManager.cancelOrder();
  });

  group('Halaman Aktivitas 3 Tab & Integrasi Pelacakan', () {
    testWidgets('Tab 1 - Dalam Proses: State Kosong (Tidak Ada Servis Berlangsung)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: CustomerActivityScreen(initialTabIndex: 0),
        ),
      );
      await tester.pumpAndSettle();

      // Memastikan Tab 'Dalam Proses' aktif & Empty State tampil (Foto 2)
      expect(find.byType(ActivityEmptyStateCard), findsOneWidget);
      expect(find.text('Tidak Ada Servis Berlangsung'), findsOneWidget);
      expect(
        find.text(
          'Semua pendingin ruangan Anda saat ini dalam kondisi terpantau optimal dan tidak memiliki tiket servis aktif.',
        ),
        findsOneWidget,
      );
      expect(find.text('Pesan Servis Sekarang'), findsOneWidget);
    });

    testWidgets('Tab 1 - Dalam Proses: Saat Ada Pesanan Berjalan (Active Order Card)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Simulasikan ada order aktif
      OrderManager.startSearchingOrder(
        customOrder: const ActiveOrderModel(
          orderId: 'ORD-8821',
          serviceTitle: 'Cuci AC 2 Unit',
          serviceDetail: '2x Cuci AC Daikin 1 PK',
          technicianName: 'Mas Adi Nugroho',
          technicianRating: 4.9,
          vehiclePlate: 'Vario B 4921 TXC',
          certification: 'Mitra BNSP',
          etaMinutes: 12,
          etaTime: '14:15 WIB',
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: CustomerActivityScreen(initialTabIndex: 0),
        ),
      );
      await tester.pumpAndSettle();

      // Harus menampilkan ActiveOrderCard, bukan empty state
      expect(find.byType(ActivityEmptyStateCard), findsNothing);
      expect(find.byType(ActiveOrderCard), findsOneWidget);
      expect(find.text('Dalam Perjalanan'), findsOneWidget);
      expect(find.text('Mas Adi Nugroho'), findsOneWidget);
      expect(find.text('Lacak Penuh (Peta & Detail)'), findsOneWidget);

      // Tekan tombol 'Lacak Penuh (Peta & Detail)' untuk membuka ActivityLiveTrackingSheet
      await tester.tap(find.text('Lacak Penuh (Peta & Detail)'));
      await tester.pumpAndSettle();

      expect(find.byType(ActivityLiveTrackingSheet), findsOneWidget);
      expect(find.byType(ActivityEnRouteView), findsOneWidget);
    });

    testWidgets('Tab 2 - Riwayat: Menampilkan List Servis Selesai & Filter Unit',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: CustomerActivityScreen(initialTabIndex: 1),
        ),
      );
      await tester.pumpAndSettle();

      // Memastikan elemen Foto 1 tampil
      expect(find.text('Riwayat Servis'), findsOneWidget);
      expect(find.text('Urutkan Terkini'), findsOneWidget);
      expect(find.byType(HistoryServiceCard), findsWidgets);
      expect(find.text('Cuci Steam Bertekanan'), findsWidgets);
      expect(find.text('Bambang Haryadi'), findsWidgets);
      expect(find.text('Pesan Lagi'), findsWidgets);

      // Uji tombol filter unit 'Semua Unit'
      await tester.tap(find.text('Semua Unit'));
      await tester.pumpAndSettle();
      expect(find.byType(HistoryServiceCard), findsWidgets);
    });

    testWidgets('Tab 3 - Semua: Menampilkan Kombinasi Pesanan Aktif & Riwayat',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Set order aktif
      OrderManager.startSearchingOrder(
        customOrder: const ActiveOrderModel(
          orderId: 'ORD-8821',
          serviceTitle: 'Cuci AC 2 Unit',
          serviceDetail: '2x Cuci AC Daikin 1 PK',
          technicianName: 'Mas Adi Nugroho',
          technicianRating: 4.9,
          vehiclePlate: 'Vario B 4921 TXC',
          certification: 'Mitra BNSP',
          etaMinutes: 12,
          etaTime: '14:15 WIB',
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: CustomerActivityScreen(initialTabIndex: 2),
        ),
      );
      await tester.pumpAndSettle();

      // Memastikan kedua section tampil
      expect(find.text('Pesanan Berlangsung'), findsOneWidget);
      expect(find.byType(ActiveOrderCard), findsOneWidget);
      expect(find.text('Riwayat Servis Selesai'), findsOneWidget);
      expect(find.byType(HistoryServiceCard), findsWidgets);
    });

    testWidgets('Navigasi Shell: Tab Aktivitas terhubung di MainNavigationShell',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: MainNavigationShell(initialIndex: 0),
        ),
      );
      await tester.pumpAndSettle();

      // Klik tab Aktivitas
      await tester.tap(find.text('Aktivitas'));
      await tester.pumpAndSettle();

      expect(find.byType(CustomerActivityScreen), findsOneWidget);
      expect(find.text('Aktivitas Saya'), findsOneWidget);
    });
  });

  group('Layar Pelacakan Servis Live (ActivityLiveTrackingSheet) 4 Sub-State', () {
    testWidgets('Sub-State 1: Dalam Perjalanan (Live Route Tracking View)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: ActivityLiveTrackingSheet(
            initialStage: ActivityOrderState.enRoute,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ActivityEnRouteView), findsOneWidget);
      expect(find.text('#KT-88421'), findsOneWidget);
      expect(find.text('Tiba dalam 6 Menit'), findsOneWidget);
      expect(find.text('Mas Adi Nugroho'), findsOneWidget);
    });

    testWidgets('Sub-State 2: Teknisi Sudah Tiba di Lokasi',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: ActivityLiveTrackingSheet(
            initialStage: ActivityOrderState.arrived,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ActivityArrivedView), findsOneWidget);
      expect(find.text('Teknisi Sudah Tiba di Lokasi'), findsOneWidget);
      expect(find.text('Teknisi Sudah Sampai'), findsOneWidget);
      expect(find.text('Sertifikasi BNSP'), findsOneWidget);
    });

    testWidgets('Sub-State 3: Sedang Dikerjakan & Temuan Masalah Lapangan',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: ActivityLiveTrackingSheet(
            initialStage: ActivityOrderState.inProgress,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ActivityInProgressView), findsOneWidget);
      expect(find.text('Sedang Dikerjakan'), findsOneWidget);
      expect(find.text('Temuan Masalah di Lapangan'), findsOneWidget);
      expect(find.text('Setujui Penambahan (Rp 125.000)'), findsOneWidget);
    });

    testWidgets('Sub-State 4: Servis Selesai, Cryo-Telemetry, Tombol Pembayaran & Layar QRIS',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: ActivityLiveTrackingSheet(
            initialStage: ActivityOrderState.completed,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ActivityCompletedView), findsOneWidget);
      expect(find.text('Servis Selesai'), findsOneWidget);
      expect(find.text('Cryo-Telemetry Digital'), findsOneWidget);
      expect(find.text('24.5°C'), findsOneWidget);
      expect(find.text('16.2°C'), findsOneWidget);

      // Verifikasi tombol pembayaran baru
      expect(find.text('Lakukan Pembayaran & Beri Ulasan'), findsOneWidget);

      // Buka Layar Pembayaran QRIS (scroll ke tombol di bawah)
      await tester.drag(find.byType(ActivityCompletedView), const Offset(0, -1100));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lakukan Pembayaran & Beri Ulasan'));
      await tester.pumpAndSettle();

      expect(find.byType(QrisPaymentScreen), findsOneWidget);
      expect(find.text('FUMI STORE'), findsOneWidget);
      expect(find.text('BOTANIA GARDEN BLOK A8 NO.05'), findsOneWidget);
      expect(find.text('NMID: ID1025427509894'), findsOneWidget);
      expect(find.text('Bagikan'), findsOneWidget);
      expect(find.text('Saya Sudah Bayar'), findsOneWidget);
    });
  });
}
