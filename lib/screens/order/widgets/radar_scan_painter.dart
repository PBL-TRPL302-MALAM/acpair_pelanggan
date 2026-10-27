import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Gojek-style animated radar canvas with concentric sonar pulse waves and 360° sweeping beam.
class RadarScanPainter extends CustomPainter {
  final double animationValue;

  RadarScanPainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    // 1. Soft radial background
    final bgPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFD6EEFF),
          const Color(0xFFE8F4FD),
          const Color(0xFFF6FAFD),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: maxRadius));
    canvas.drawCircle(center, maxRadius, bgPaint);

    // 2. Static grid guide rings
    final ringPaint = Paint()
      ..color = const Color(0xFF93C5FD).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int i = 1; i <= 4; i++) {
      final r = maxRadius * (i / 4.0);
      canvas.drawCircle(center, r, ringPaint);
    }

    // Crosshair lines
    final crosshairPaint = Paint()
      ..color = const Color(0xFF93C5FD).withValues(alpha: 0.25)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx - maxRadius, center.dy),
      Offset(center.dx + maxRadius, center.dy),
      crosshairPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxRadius),
      Offset(center.dx, center.dy + maxRadius),
      crosshairPaint,
    );

    // 3. Staggered Gojek-style expanding sonar waves (3 concentric ripple rings)
    for (int i = 0; i < 3; i++) {
      final progress = (animationValue + i / 3.0) % 1.0;
      final waveRadius = maxRadius * progress;
      final waveAlpha = math.sin(progress * math.pi).clamp(0.0, 1.0);

      final wavePaint = Paint()
        ..color = const Color(0xFF0077C8).withValues(alpha: 0.32 * waveAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2;
      canvas.drawCircle(center, waveRadius, wavePaint);
    }

    // 4. Rotating sweep beam (Gojek / Grab scanning sector)
    final sweepAngle = animationValue * 2 * math.pi;
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        center: Alignment.center,
        startAngle: 0.0,
        endAngle: math.pi / 2,
        colors: [
          Colors.transparent,
          const Color(0xFF0077C8).withValues(alpha: 0.16),
        ],
        transform: GradientRotation(sweepAngle),
      ).createShader(Rect.fromCircle(center: center, radius: maxRadius));
    canvas.drawCircle(center, maxRadius, sweepPaint);

    // Leading edge beam line
    final leadingBeamPaint = Paint()
      ..color = const Color(0xFF006699).withValues(alpha: 0.35)
      ..strokeWidth = 1.5;
    final edgePoint = Offset(
      center.dx + maxRadius * math.cos(sweepAngle + math.pi / 2),
      center.dy + maxRadius * math.sin(sweepAngle + math.pi / 2),
    );
    canvas.drawLine(center, edgePoint, leadingBeamPaint);

    // Center glow core
    final corePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF0077C8).withValues(alpha: 0.30),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: 40));
    canvas.drawCircle(center, 40, corePaint);
  }

  @override
  bool shouldRepaint(covariant RadarScanPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
