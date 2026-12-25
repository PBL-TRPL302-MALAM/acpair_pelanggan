import 'package:flutter/material.dart';

class AppColors {
  // Brand Primary (aligned with acpair_teknisi)
  static const Color primary = Color(0xFF0073B7);
  static const Color primaryHover = Color(0xFF005E96);
  static const Color primaryLight = Color(0xFFE0F2FE);
  static const Color primaryLighter = Color(0xFFF0F9FF);
  static const Color primaryDark = Color(0xFF0B2545);

  // Legacy Brand Blues (mapped to clean teknisi palette for compatibility)
  static const Color primaryBlue = primary;
  static const Color primaryDarkBlue = Color(0xFF0B2D5C);
  static const Color primaryNavy = primaryDark;
  static const Color brandTitle = Color(0xFF0B2D5C);

  // Backgrounds & Surfaces
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF8FAFC);
  static const Color pageBackground = Color(0xFFF3F7FB);
  static const Color pageBackgroundGradientStart = Color(0xFFEAF2FA);
  static const Color pageBackgroundGradientMid = Color(0xFFF3F7FB);
  static const Color pageBackgroundGradientEnd = Color(0xFFF6F9FC);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color inputBackground = Color(0xFFEEF3F9);

  // Badge Trust & Semantic Badges
  static const Color badgeBackground = Color(0xFFE0F2FE);
  static const Color badgeText = Color(0xFF0369A1);
  static const Color badgeIcon = primary;

  static const Color badgeRedBg = Color(0xFFFEE2E2);
  static const Color badgeRedText = Color(0xFFDC2626);
  static const Color badgeGreenBg = Color(0xFFDCFCE7);
  static const Color badgeGreenText = Color(0xFF16A34A);
  static const Color badgeBlueBg = Color(0xFFE0F2FE);
  static const Color badgeBlueText = Color(0xFF0369A1);
  static const Color badgeGrayBg = Color(0xFFF1F5F9);
  static const Color badgeGrayText = Color(0xFF475569);

  // Text Colors
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);

  static const Color textHeadline = textPrimary;
  static const Color textSubtitle = textMuted;
  static const Color textHintGreen = Color(0xFF10B981);
  static const Color textDark = textPrimary;

  // Borders & Dividers
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderInput = Color(0xFFCBD5E1);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color dividerColor = Color(0xFFCBD5E1);

  // Accents & Status
  static const Color whatsappGreen = Color(0xFF25D366);
  static const Color success = Color(0xFF10B981);
  static const Color successDark = Color(0xFF059669);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
}
