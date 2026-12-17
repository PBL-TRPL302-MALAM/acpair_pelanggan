import 'package:flutter_test/flutter_test.dart';
import 'package:acpair_pelanggan/models/customer_order_model.dart';
import 'package:acpair_pelanggan/screens/activity/widgets/order_tracking_map_card.dart';

void main() {
  group('OrderTrackingMapCard polling rules', () {
    test('default pollInterval is 30 seconds', () {
      final order = CustomerOrderModel(
        id: 1,
        pelangganId: 10,
        layananId: 2,
        namaLayanan: 'Cuci AC',
        lokasiLat: -6.9175,
        lokasiLng: 107.6191,
        alamatDetail: 'Jl. Merdeka 1',
        jadwal: '2026-12-16 10:00:00',
        status: 'menuju_lokasi',
        biayaUtama: 75000,
        biayaTambahanTotal: 0,
        biayaFinal: 75000,
        statusPembayaran: 'belum_bayar',
      );
      final card = OrderTrackingMapCard(order: order);
      expect(card.pollInterval, const Duration(seconds: 30));
    });

    test('polling is eligible only for diterima and menuju_lokasi, and stops for dikerjakan and selesai', () {
      expect(OrderTrackingMapCard.isPollingEligibleStatus('diterima'), isTrue);
      expect(
        OrderTrackingMapCard.isPollingEligibleStatus('menuju_lokasi'),
        isTrue,
      );
      expect(
        OrderTrackingMapCard.isPollingEligibleStatus('dikerjakan'),
        isFalse,
      );
      expect(OrderTrackingMapCard.isPollingEligibleStatus('selesai'), isFalse);
      expect(
        OrderTrackingMapCard.isPollingEligibleStatus('dibatalkan'),
        isFalse,
      );
      expect(OrderTrackingMapCard.isPollingEligibleStatus('pending'), isFalse);
    });
  });
}
