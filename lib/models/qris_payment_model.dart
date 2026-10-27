class QrisPaymentModel {
  final String orderId;
  final int grossAmount;
  final String formattedAmount;
  final String merchantName;
  final String merchantLocation;
  final String nmid;
  final String qrAsset;
  final DateTime expiryTime;
  final String transactionStatus; // 'pending' | 'settlement' | 'expire'
  final int customerRating;
  final int tipAmount;
  final String serviceTitle;
  final String technicianName;

  const QrisPaymentModel({
    required this.orderId,
    required this.grossAmount,
    required this.formattedAmount,
    this.merchantName = 'FUMI STORE',
    this.merchantLocation = 'BOTANIA GARDEN BLOK A8 NO.05',
    this.nmid = 'ID1025427509894',
    this.qrAsset = 'icon/qris_dummy.png',
    required this.expiryTime,
    this.transactionStatus = 'pending',
    this.customerRating = 5,
    this.tipAmount = 0,
    this.serviceTitle = 'Cuci AC Daikin Inverter 1 PK',
    this.technicianName = 'Mas Adi Nugroho',
  });

  bool get isSettlement => transactionStatus == 'settlement';
  bool get isPending => transactionStatus == 'pending';

  QrisPaymentModel copyWith({
    String? orderId,
    int? grossAmount,
    String? formattedAmount,
    String? merchantName,
    String? merchantLocation,
    String? nmid,
    String? qrAsset,
    DateTime? expiryTime,
    String? transactionStatus,
    int? customerRating,
    int? tipAmount,
    String? serviceTitle,
    String? technicianName,
  }) {
    return QrisPaymentModel(
      orderId: orderId ?? this.orderId,
      grossAmount: grossAmount ?? this.grossAmount,
      formattedAmount: formattedAmount ?? this.formattedAmount,
      merchantName: merchantName ?? this.merchantName,
      merchantLocation: merchantLocation ?? this.merchantLocation,
      nmid: nmid ?? this.nmid,
      qrAsset: qrAsset ?? this.qrAsset,
      expiryTime: expiryTime ?? this.expiryTime,
      transactionStatus: transactionStatus ?? this.transactionStatus,
      customerRating: customerRating ?? this.customerRating,
      tipAmount: tipAmount ?? this.tipAmount,
      serviceTitle: serviceTitle ?? this.serviceTitle,
      technicianName: technicianName ?? this.technicianName,
    );
  }
}
