import 'package:flutter/material.dart';

class RegisteredAcUnitModel {
  final String id;
  final String roomName;
  final String brand;
  final String pk;
  final String lastServiceDate;
  final String nextServiceSchedule;
  final String healthStatus;
  final bool isDueForService;
  final IconData icon;

  const RegisteredAcUnitModel({
    required this.id,
    required this.roomName,
    required this.brand,
    required this.pk,
    required this.lastServiceDate,
    required this.nextServiceSchedule,
    required this.healthStatus,
    this.isDueForService = false,
    this.icon = Icons.ac_unit_rounded,
  });

  RegisteredAcUnitModel copyWith({
    String? id,
    String? roomName,
    String? brand,
    String? pk,
    String? lastServiceDate,
    String? nextServiceSchedule,
    String? healthStatus,
    bool? isDueForService,
  }) {
    return RegisteredAcUnitModel(
      id: id ?? this.id,
      roomName: roomName ?? this.roomName,
      brand: brand ?? this.brand,
      pk: pk ?? this.pk,
      lastServiceDate: lastServiceDate ?? this.lastServiceDate,
      nextServiceSchedule: nextServiceSchedule ?? this.nextServiceSchedule,
      healthStatus: healthStatus ?? this.healthStatus,
      isDueForService: isDueForService ?? this.isDueForService,
      icon: icon,
    );
  }
}

class UserAddressModel {
  final String id;
  final String label;
  final String fullAddress;
  final String detailNote;
  final double? latitude;
  final double? longitude;
  final bool isPrimary;

  const UserAddressModel({
    required this.id,
    required this.label,
    required this.fullAddress,
    this.detailNote = '',
    this.latitude,
    this.longitude,
    this.isPrimary = false,
  });

  UserAddressModel copyWith({
    String? id,
    String? label,
    String? fullAddress,
    String? detailNote,
    double? latitude,
    double? longitude,
    bool? isPrimary,
  }) {
    return UserAddressModel(
      id: id ?? this.id,
      label: label ?? this.label,
      fullAddress: fullAddress ?? this.fullAddress,
      detailNote: detailNote ?? this.detailNote,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }
}

class UserProfileModel {
  final String id;
  final String name;
  final String phoneNumber;
  final String alamatDetail;
  final double? lokasiLat;
  final double? lokasiLng;
  final String? fotoProfil;
  final String avatarAsset;
  final bool isPhoneVerified;
  final int registeredUnitsCount;
  final int completedServicesCount;

  const UserProfileModel({
    this.id = '',
    this.name = '',
    this.phoneNumber = '',
    this.alamatDetail = '',
    this.lokasiLat,
    this.lokasiLng,
    this.fotoProfil,
    this.avatarAsset = 'icon/customer_avatar.jpg',
    this.isPhoneVerified = true,
    this.registeredUnitsCount = 0,
    this.completedServicesCount = 0,
  });

  /// Mengambil inisial nama satu huruf kapital (contoh: "Dwiki" -> "D", fallback "?" jika kosong)
  String get initials {
    final clean = name.trim();
    if (clean.isEmpty) return '?';
    return clean[0].toUpperCase();
  }

  UserProfileModel copyWith({
    String? id,
    String? name,
    String? phoneNumber,
    String? alamatDetail,
    double? lokasiLat,
    double? lokasiLng,
    String? fotoProfil,
    String? avatarAsset,
    bool? isPhoneVerified,
    int? registeredUnitsCount,
    int? completedServicesCount,
  }) {
    return UserProfileModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      alamatDetail: alamatDetail ?? this.alamatDetail,
      lokasiLat: lokasiLat ?? this.lokasiLat,
      lokasiLng: lokasiLng ?? this.lokasiLng,
      fotoProfil: fotoProfil ?? this.fotoProfil,
      avatarAsset: avatarAsset ?? this.avatarAsset,
      isPhoneVerified: isPhoneVerified ?? this.isPhoneVerified,
      registeredUnitsCount: registeredUnitsCount ?? this.registeredUnitsCount,
      completedServicesCount:
          completedServicesCount ?? this.completedServicesCount,
    );
  }
}
