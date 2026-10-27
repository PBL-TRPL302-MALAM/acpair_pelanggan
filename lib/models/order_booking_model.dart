import 'package:flutter/material.dart';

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
  cash,
  qris,
}

class OrderBookingState {
  String selectedTypeId;
  String selectedPk;
  String selectedBrand;
  int unitCount;
  Set<String> selectedComplaints;
  bool hasLeakPhoto;
  String? leakPhotoPath;
  String outdoorPlacement;
  ScheduleType scheduleType;
  String reservationDate;
  String reservationTime;
  String specialNotes;
  String addressTitle;
  String addressDetail;
  String addressNote;
  PaymentMethod paymentMethod;

  OrderBookingState({
    this.selectedTypeId = 'split_wall',
    this.selectedPk = '1 PK',
    this.selectedBrand = 'Panasonic',
    this.unitCount = 2,
    Set<String>? selectedComplaints,
    this.hasLeakPhoto = true,
    this.leakPhotoPath = 'icon/ac_leak_sample.jpg',
    this.outdoorPlacement = 'Lantai 1 / Akses Mudah Terjangkau',
    this.scheduleType = ScheduleType.quickEmergency,
    this.reservationDate = 'Hari Ini, 24 Okt',
    this.reservationTime = '14:00 - 16:00',
    this.specialNotes = '',
    this.addressTitle = 'Rumah / Apartemen • Unit 502',
    this.addressDetail = 'Jl. Sudirman No. 42, Tower B Lt. 5, Jaksel',
    this.addressNote = 'Patokan: Dekat Lobby Utama, Bell Kamar No. 502',
    this.paymentMethod = PaymentMethod.cash,
  }) : selectedComplaints = selectedComplaints ??
            {'Kurang Dingin / Hangat', 'Bocor Air / Menetes'};

  static const List<AcTypeOption> availableTypes = [
    AcTypeOption(
      id: 'split_wall',
      title: 'Split Wall',
      subtitle: 'Umum di hunian',
      icon: Icons.ac_unit_rounded,
    ),
    AcTypeOption(
      id: 'cassette',
      title: 'Cassette',
      subtitle: 'Plafon kantor',
      icon: Icons.grid_view_rounded,
    ),
    AcTypeOption(
      id: 'floor_standing',
      title: 'Floor Standing',
      subtitle: 'Aula & gedung',
      icon: Icons.crop_portrait_rounded,
    ),
    AcTypeOption(
      id: 'inverter_smart',
      title: 'Inverter Smart',
      subtitle: 'Hemat energi',
      icon: Icons.bolt_rounded,
    ),
  ];

  static const List<String> availablePk = [
    '½ PK',
    '¾ PK',
    '1 PK',
    '1.5 PK',
    '2 PK',
  ];

  static const List<String> availableBrands = [
    'Daikin',
    'Panasonic',
    'Sharp',
    'LG',
    'Gree',
    'Lainnya',
  ];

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

  // Price calculations matching Figma Rp 135.000 for 2 units
  int get serviceBasePrice => unitCount * 75000;
  int get freonCheckPrice => 0; // GRATIS
  int get transportFee => 10000;
  int get bundleDiscount => unitCount >= 2 ? 25000 : 0;
  int get finalTotal => (serviceBasePrice + transportFee) - bundleDiscount;

  String get formattedTotal {
    final s = finalTotal.toString();
    if (s.length > 3) {
      final prefix = s.substring(0, s.length - 3);
      final suffix = s.substring(s.length - 3);
      return 'Rp $prefix.$suffix';
    }
    return 'Rp $s';
  }

  String get typeTitle {
    final type = availableTypes.firstWhere(
      (t) => t.id == selectedTypeId,
      orElse: () => availableTypes.first,
    );
    return type.title;
  }
}
