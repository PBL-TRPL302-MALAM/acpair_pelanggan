import '../models/qris_payment_model.dart';
import '../models/activity_order_model.dart';

class MockMidtransService {
  /// Membuat objek transaksi QRIS dinamis (siap diganti Midtrans Core API `/v2/charge`)
  static QrisPaymentModel createTransactionFromOrder({
    required ActivityOrderModel order,
    int rating = 5,
    int tipAmount = 0,
  }) {
    final basePrice = order.originalPrice +
        (order.isAdditionApproved ? order.additionalFee : 0);
    final totalAmount = basePrice + tipAmount;

    return QrisPaymentModel(
      orderId: order.orderCode.replaceAll('#', ''),
      grossAmount: totalAmount,
      formattedAmount: _formatRupiah(totalAmount),
      merchantName: 'FUMI STORE',
      merchantLocation: 'BOTANIA GARDEN BLOK A8 NO.05',
      nmid: 'ID1025427509894',
      qrAsset: 'icon/qris_dummy.png',
      expiryTime: DateTime.now().add(const Duration(minutes: 15)),
      transactionStatus: 'pending',
      customerRating: rating,
      tipAmount: tipAmount,
      serviceTitle: order.serviceTitle,
      technicianName: order.technicianName,
    );
  }

  /// Format angka ke representasi Rupiah Indonesia
  static String _formatRupiah(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write('.');
      }
    }
    return 'Rp ${buffer.toString().split('').reversed.join('')}';
  }
}
