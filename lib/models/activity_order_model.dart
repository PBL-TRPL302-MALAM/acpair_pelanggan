import 'package:flutter/material.dart';

enum ActivityOrderState {
  enRoute, // 1. Dalam Perjalanan (Live Route Map Tracking)
  arrived, // 2. Teknisi Sudah Tiba di Lokasi / Gerbang
  inProgress, // 3. Sedang Dikerjakan & Temuan Masalah Lapangan
  completed, // 4. Servis Selesai, Cryo-Telemetry & Ulasan
}

class FieldIssueItem {
  final int number;
  final String title;
  final String description;
  final String feeName;
  final String priceText;
  final int priceValue;
  final bool isFree;
  final IconData icon;

  const FieldIssueItem({
    required this.number,
    required this.title,
    required this.description,
    required this.feeName,
    required this.priceText,
    this.priceValue = 0,
    this.isFree = false,
    this.icon = Icons.error_outline_rounded,
  });
}

class CryoTelemetryData {
  final double initialTemp;
  final double finalTemp;
  final int freonPsi;
  final String freonType;
  final double compressorAmps;
  final String compressorNote;

  const CryoTelemetryData({
    this.initialTemp = 24.5,
    this.finalTemp = 16.2,
    this.freonPsi = 78,
    this.freonType = 'Normal R32 Inverter',
    this.compressorAmps = 3.6,
    this.compressorNote = 'Hemat Energi',
  });

  double get deltaTemp => finalTemp - initialTemp;
}

class ActivityOrderModel {
  final String orderCode;
  final String serviceTitle;
  final String serviceSubtitle;
  final String locationAddress;
  final String roomName;
  final String technicianName;
  final double technicianRating;
  final int technicianReviewCount;
  final int technicianCompletedJobs;
  final String technicianPlate;
  final String technicianId;
  final String technicianCert;
  final int etaMinutes;
  final String etaDistance;
  final int originalPrice;
  final int additionalFee;
  final bool isAdditionApproved;
  final bool isAdditionRejected;
  final CryoTelemetryData telemetry;
  final List<FieldIssueItem> fieldIssues;
  final ActivityOrderState currentState;

  const ActivityOrderModel({
    this.orderCode = '#KT-88421',
    this.serviceTitle = '2× Cuci AC Daikin Inverter 1 PK',
    this.serviceSubtitle =
        'Pembersihan Evaporator, Fan Blower & Filter Bio-Antibakteri',
    this.locationAddress = 'Jl. Sudirman No. 42',
    this.roomName = 'Kamar Tidur Utama (1 PK)',
    this.technicianName = 'Mas Adi Nugroho',
    this.technicianRating = 4.9,
    this.technicianReviewCount = 528,
    this.technicianCompletedJobs = 1420,
    this.technicianPlate = 'Honda Vario • B 4921 TXC',
    this.technicianId = 'ACP-TECH-09',
    this.technicianCert = 'Sertifikasi BNSP',
    this.etaMinutes = 6,
    this.etaDistance = '1.4 km',
    this.originalPrice = 135000,
    this.additionalFee = 125000,
    this.isAdditionApproved = false,
    this.isAdditionRejected = false,
    this.telemetry = const CryoTelemetryData(),
    this.fieldIssues = const [
      FieldIssueItem(
        number: 1,
        title: '1. Kapasitor Kompresor Melemah',
        description:
            'Kapasitas tersisa 15µF (standar 30µF). Kompresor rawan overheat & mati mendadak.',
        feeName: 'Ganti Kapasitor Original 30µF',
        priceText: 'Rp 125.000',
        priceValue: 125000,
        isFree: false,
        icon: Icons.error_outline_rounded,
      ),
      FieldIssueItem(
        number: 2,
        title: '2. Kabel Sambungan Indoor Terkelupas',
        description: 'Berisiko korsleting listrik pada jalur daya utama.',
        feeName: 'Isolasi & Kerapian Kabel Daya',
        priceText: 'Gratis (Termasuk)',
        priceValue: 0,
        isFree: true,
        icon: Icons.electric_bolt_rounded,
      ),
    ],
    this.currentState = ActivityOrderState.enRoute,
  });

  ActivityOrderModel copyWith({
    String? orderCode,
    String? serviceTitle,
    String? serviceSubtitle,
    String? locationAddress,
    String? roomName,
    String? technicianName,
    double? technicianRating,
    int? technicianReviewCount,
    int? technicianCompletedJobs,
    String? technicianPlate,
    String? technicianId,
    String? technicianCert,
    int? etaMinutes,
    String? etaDistance,
    int? originalPrice,
    int? additionalFee,
    bool? isAdditionApproved,
    bool? isAdditionRejected,
    CryoTelemetryData? telemetry,
    List<FieldIssueItem>? fieldIssues,
    ActivityOrderState? currentState,
  }) {
    return ActivityOrderModel(
      orderCode: orderCode ?? this.orderCode,
      serviceTitle: serviceTitle ?? this.serviceTitle,
      serviceSubtitle: serviceSubtitle ?? this.serviceSubtitle,
      locationAddress: locationAddress ?? this.locationAddress,
      roomName: roomName ?? this.roomName,
      technicianName: technicianName ?? this.technicianName,
      technicianRating: technicianRating ?? this.technicianRating,
      technicianReviewCount:
          technicianReviewCount ?? this.technicianReviewCount,
      technicianCompletedJobs:
          technicianCompletedJobs ?? this.technicianCompletedJobs,
      technicianPlate: technicianPlate ?? this.technicianPlate,
      technicianId: technicianId ?? this.technicianId,
      technicianCert: technicianCert ?? this.technicianCert,
      etaMinutes: etaMinutes ?? this.etaMinutes,
      etaDistance: etaDistance ?? this.etaDistance,
      originalPrice: originalPrice ?? this.originalPrice,
      additionalFee: additionalFee ?? this.additionalFee,
      isAdditionApproved: isAdditionApproved ?? this.isAdditionApproved,
      isAdditionRejected: isAdditionRejected ?? this.isAdditionRejected,
      telemetry: telemetry ?? this.telemetry,
      fieldIssues: fieldIssues ?? this.fieldIssues,
      currentState: currentState ?? this.currentState,
    );
  }
}
