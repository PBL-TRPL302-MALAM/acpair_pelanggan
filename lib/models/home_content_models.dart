import 'package:flutter/material.dart';

class ServiceCategoryItem {
  final String id;
  final String title;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;

  const ServiceCategoryItem({
    required this.id,
    required this.title,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
  });
}

class GuaranteeItem {
  final String title;
  final String subtitle;
  final IconData icon;

  const GuaranteeItem({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

class MaintenanceTipItem {
  final String id;
  final String tag;
  final String title;
  final String readTime;
  final String viewCount;
  final IconData icon;
  final Color tagBgColor;
  final Color tagTextColor;

  const MaintenanceTipItem({
    required this.id,
    required this.tag,
    required this.title,
    required this.readTime,
    required this.viewCount,
    required this.icon,
    required this.tagBgColor,
    required this.tagTextColor,
  });
}

class ActiveOrderModel {
  final String orderId;
  final String serviceTitle;
  final String serviceDetail;
  final String technicianName;
  final double technicianRating;
  final String vehiclePlate;
  final String certification;
  final int etaMinutes;
  final String etaTime;
  final int stepIndex; // 0: Diterima, 1: Perjalanan, 2: Pengerjaan, 3: Selesai

  const ActiveOrderModel({
    required this.orderId,
    required this.serviceTitle,
    required this.serviceDetail,
    required this.technicianName,
    required this.technicianRating,
    required this.vehiclePlate,
    required this.certification,
    required this.etaMinutes,
    required this.etaTime,
    this.stepIndex = 1,
  });
}

class HomeStaticContent {
  HomeStaticContent._();

  static const List<GuaranteeItem> guarantees = [
    GuaranteeItem(
      title: 'Garansi 30 Hari',
      subtitle: 'Bebas Bocor Ulang',
      icon: Icons.shield_outlined,
    ),
    GuaranteeItem(
      title: 'Mitra BNSP',
      subtitle: '100% Terverifikasi',
      icon: Icons.badge_outlined,
    ),
    GuaranteeItem(
      title: 'Tarif Pasti',
      subtitle: 'Tanpa Siluman',
      icon: Icons.receipt_long_outlined,
    ),
  ];

  static const List<MaintenanceTipItem> tips = [
    MaintenanceTipItem(
      id: 'tip-1',
      tag: 'TIPS PRAKTIS',
      title: 'Kenapa AC Tiba-tiba Meneteskan Air di Dalam Ruangan?',
      readTime: '2 menit baca',
      viewCount: '1.4k dibaca',
      icon: Icons.water_drop_outlined,
      tagBgColor: Color(0xFFEFF6FF),
      tagTextColor: Color(0xFF0284C7),
    ),
    MaintenanceTipItem(
      id: 'tip-2',
      tag: 'HEMAT LISTRIK',
      title: 'Cara Menjaga AC Tetap Awet & Hemat Listrik Harian',
      readTime: '3 menit baca',
      viewCount: '2.1k dibaca',
      icon: Icons.bolt_rounded,
      tagBgColor: Color(0xFFF0FDF4),
      tagTextColor: Color(0xFF16A34A),
    ),
    MaintenanceTipItem(
      id: 'tip-3',
      tag: 'KESEHATAN',
      title: 'Ciri Filter AC Kotor yang Bisa Memicu Alergi dan Batuk',
      readTime: '4 menit baca',
      viewCount: '980 dibaca',
      icon: Icons.health_and_safety_outlined,
      tagBgColor: Color(0xFFFEF2F2),
      tagTextColor: Color(0xFFDC2626),
    ),
  ];
}
