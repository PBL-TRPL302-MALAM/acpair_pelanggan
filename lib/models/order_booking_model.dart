import 'package:flutter/material.dart';
import '../services/location_service.dart';
import 'customer_order_model.dart';
import 'layanan_model.dart';
import 'unit_ac_model.dart';

class AcTypeOption {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;

  const AcTypeOption({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

enum ScheduleType {
  quickEmergency,
  reservation,
}

enum PaymentMethod {
  qris,
  tunai,
}

class OrderBookingState {
  LayananModel? selectedLayanan;
  UnitAcModel? selectedUnitAc;

  int unitCount;
  Set<String> selectedComplaints;
  String outdoorPlacement;
  ScheduleType scheduleType;
  DateTime scheduledDateTime;
  String specialNotes;

  String addressDetail;
  double lokasiLat;
  double lokasiLng;
  PaymentMethod paymentMethod;

  OrderBookingState({
    this.selectedLayanan,
    this.selectedUnitAc,
    this.unitCount = 1,
    Set<String>? selectedComplaints,
    this.outdoorPlacement = 'Lantai 1 / Akses Mudah Terjangkau',
    this.scheduleType = ScheduleType.quickEmergency,
    DateTime? scheduledDateTime,
    this.specialNotes = '',
    this.addressDetail = '',
    this.lokasiLat = LocationService.defaultBatamLat,
    this.lokasiLng = LocationService.defaultBatamLng,
    this.paymentMethod = PaymentMethod.qris,
  })  : selectedComplaints = selectedComplaints ?? <String>{},
        scheduledDateTime =
            scheduledDateTime ?? DateTime.now().add(const Duration(minutes: 30));

  static const List<String> availableComplaints = [
    'Kurang Dingin / Hangat',
    'Bau Tidak Sedap',
    'Bocor Air / Menetes',
    'Suara Bising / Bergetar',
  ];

  static const List<String> availableOutdoorPlacements = [
    'Lantai 1 / Akses Mudah Terjangkau',
    'Lantai 2 (Perlu tangga extend > 3 meter)',
    'Outdoor di Balkon / Breket Luar (Memerlukan safety harness teknisi)',
  ];

  String get typeTitle => selectedUnitAc?.jenisAc ?? 'AC Umum';
  String get selectedBrand => selectedUnitAc?.merek ?? 'Belum ditentukan';
  String get selectedPk => selectedUnitAc?.kapasitasPk ?? '-';

  String get paymentMethodCode =>
      paymentMethod == PaymentMethod.tunai ? 'tunai' : 'qris';

  String get paymentMethodLabel =>
      paymentMethod == PaymentMethod.tunai ? 'Tunai (Cash)' : 'QRIS';

  double get serviceBasePrice => selectedLayanan?.harga ?? 0.0;
  double get additionalFee => 0.0;
  double get finalTotal => serviceBasePrice + additionalFee;

  String get formattedBasePrice =>
      CustomerOrderModel.formatRupiah(serviceBasePrice);
  String get formattedTotal => CustomerOrderModel.formatRupiah(finalTotal);

  DateTime get effectiveScheduleDateTime {
    if (scheduleType == ScheduleType.quickEmergency) {
      return DateTime.now().add(const Duration(minutes: 30));
    }
    return scheduledDateTime;
  }

  /// Format YYYY-MM-DD HH:mm:ss untuk kolom MySQL `orders.jadwal`
  String get jadwalForApi {
    final dt = effectiveScheduleDateTime;
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$min:$s';
  }

  String get formattedReservationDate {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final dt = scheduledDateTime;
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  String get formattedReservationTime {
    final dt = scheduledDateTime;
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} WIB';
  }

  String get formattedEffectiveSchedule {
    if (scheduleType == ScheduleType.quickEmergency) {
      return 'Panggilan Cepat (~30 Menit Menuju Lokasi)';
    }
    return '$formattedReservationDate • $formattedReservationTime';
  }
}
