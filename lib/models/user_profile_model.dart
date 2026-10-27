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
  final String label; // contoh: Rumah Utama, Apartemen
  final String fullAddress;
  final String detailNote; // patokan / pagar / satpam
  final bool isPrimary;

  const UserAddressModel({
    required this.id,
    required this.label,
    required this.fullAddress,
    this.detailNote = '',
    this.isPrimary = false,
  });

  UserAddressModel copyWith({
    String? id,
    String? label,
    String? fullAddress,
    String? detailNote,
    bool? isPrimary,
  }) {
    return UserAddressModel(
      id: id ?? this.id,
      label: label ?? this.label,
      fullAddress: fullAddress ?? this.fullAddress,
      detailNote: detailNote ?? this.detailNote,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }
}

class UserProfileModel {
  final String name;
  final String phoneNumber;
  final String email;
  final String avatarAsset;
  final String memberTier;
  final bool isPhoneVerified;
  final int registeredUnitsCount;
  final int completedServicesCount;
  final int warrantyDaysLeft;

  const UserProfileModel({
    this.name = 'Fauzi Saputra',
    this.phoneNumber = '+62 812-8821-9902',
    this.email = 'fauzi.saputra@example.com',
    this.avatarAsset = 'icon/customer_avatar.jpg',
    this.memberTier = 'ACPair Prioritas • Gold Member',
    this.isPhoneVerified = true,
    this.registeredUnitsCount = 3,
    this.completedServicesCount = 14,
    this.warrantyDaysLeft = 30,
  });

  UserProfileModel copyWith({
    String? name,
    String? phoneNumber,
    String? email,
    String? avatarAsset,
    String? memberTier,
    bool? isPhoneVerified,
    int? registeredUnitsCount,
    int? completedServicesCount,
    int? warrantyDaysLeft,
  }) {
    return UserProfileModel(
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      avatarAsset: avatarAsset ?? this.avatarAsset,
      memberTier: memberTier ?? this.memberTier,
      isPhoneVerified: isPhoneVerified ?? this.isPhoneVerified,
      registeredUnitsCount: registeredUnitsCount ?? this.registeredUnitsCount,
      completedServicesCount:
          completedServicesCount ?? this.completedServicesCount,
      warrantyDaysLeft: warrantyDaysLeft ?? this.warrantyDaysLeft,
    );
  }
}
