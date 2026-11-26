import 'package:flutter/material.dart';

class NotificationModel {
  final int id;
  final String judul;
  final String pesan;
  final String? tipe;
  final int? orderId;
  final String waktu;

  const NotificationModel({
    required this.id,
    required this.judul,
    required this.pesan,
    this.tipe,
    this.orderId,
    required this.waktu,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0;

    final rawOrderId = json['order_id'];
    final orderId = rawOrderId is int
        ? rawOrderId
        : int.tryParse(rawOrderId?.toString() ?? '');

    return NotificationModel(
      id: id,
      judul: (json['judul'] ?? 'Notifikasi').toString().trim(),
      pesan: (json['pesan'] ?? '').toString().trim(),
      tipe: json['tipe']?.toString().trim(),
      orderId: (orderId != null && orderId > 0) ? orderId : null,
      waktu: (json['waktu'] ?? '').toString().trim(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'judul': judul,
        'pesan': pesan,
        'tipe': tipe,
        'order_id': orderId,
        'waktu': waktu,
      };

  String get displayWaktu {
    if (waktu.trim().isEmpty) return '-';
    try {
      final dt = DateTime.tryParse(waktu.replaceFirst(' ', 'T'));
      if (dt != null) {
        final now = DateTime.now();
        final diff = now.difference(dt);
        if (diff.inMinutes < 1) return 'Baru saja';
        if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
        if (diff.inHours < 24 && dt.day == now.day) {
          final hh = dt.hour.toString().padLeft(2, '0');
          final mm = dt.minute.toString().padLeft(2, '0');
          return 'Hari ini, $hh:$mm';
        }
        final dd = dt.day.toString().padLeft(2, '0');
        final mm = dt.month.toString().padLeft(2, '0');
        final yyyy = dt.year.toString();
        final hh = dt.hour.toString().padLeft(2, '0');
        final min = dt.minute.toString().padLeft(2, '0');
        return '$dd/$mm/$yyyy $hh:$min';
      }
    } catch (_) {}
    return waktu;
  }

  IconData get iconData {
    final t = (tipe ?? '').toLowerCase();
    final j = judul.toLowerCase();
    if (t.contains('pembayaran') || j.contains('bayar') || j.contains('lunas')) {
      return Icons.check_circle_rounded;
    }
    if (t.contains('temuan') || j.contains('temuan')) {
      return Icons.assignment_late_rounded;
    }
    if (j.contains('selesai')) {
      return Icons.task_alt_rounded;
    }
    if (j.contains('menuju')) {
      return Icons.delivery_dining_rounded;
    }
    if (j.contains('dikerjakan')) {
      return Icons.build_circle_rounded;
    }
    return Icons.notifications_active_rounded;
  }

  Color get iconColor {
    final t = (tipe ?? '').toLowerCase();
    final j = judul.toLowerCase();
    if (t.contains('pembayaran') || j.contains('lunas') || j.contains('selesai')) {
      return const Color(0xFF16A34A);
    }
    if (t.contains('temuan') || j.contains('temuan')) {
      return const Color(0xFFD97706);
    }
    return const Color(0xFF0284C7);
  }

  Color get iconBgColor {
    final t = (tipe ?? '').toLowerCase();
    final j = judul.toLowerCase();
    if (t.contains('pembayaran') || j.contains('lunas') || j.contains('selesai')) {
      return const Color(0xFFDCFCE7);
    }
    if (t.contains('temuan') || j.contains('temuan')) {
      return const Color(0xFFFEF3C7);
    }
    return const Color(0xFFE0F2FE);
  }
}
