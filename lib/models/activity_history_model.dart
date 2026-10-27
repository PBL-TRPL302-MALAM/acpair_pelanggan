enum ServiceStatus {
  completed, // Selesai
  inProgress, // Sedang Berjalan
  cancelled, // Dibatalkan
}

class ActivityHistoryItem {
  final String id;
  final String orderCode;
  final String serviceTitle;
  final String dateText;
  final DateTime dateTime;
  final String technicianName;
  final String technicianSubtitle;
  final String technicianAvatar;
  final int price;
  final String formattedPrice;
  final String unitName;
  final String address;
  final ServiceStatus status;
  final double rating;

  const ActivityHistoryItem({
    required this.id,
    required this.orderCode,
    required this.serviceTitle,
    required this.dateText,
    required this.dateTime,
    required this.technicianName,
    this.technicianSubtitle = 'Teknisi Terverifikasi',
    this.technicianAvatar = 'icon/technician_avatar.jpg',
    required this.price,
    required this.formattedPrice,
    required this.unitName,
    this.address = 'Jl. Sudirman No. 42, Jakarta',
    this.status = ServiceStatus.completed,
    this.rating = 5.0,
  });
}
