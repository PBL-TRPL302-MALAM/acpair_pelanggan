import 'package:flutter/material.dart';

class InteractiveMapPreview extends StatefulWidget {
  final VoidCallback? onFullscreenTap;

  const InteractiveMapPreview({
    super.key,
    this.onFullscreenTap,
  });

  @override
  State<InteractiveMapPreview> createState() => _InteractiveMapPreviewState();
}

class _InteractiveMapPreviewState extends State<InteractiveMapPreview>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFE5EDF0),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Stack(
          children: [
            // Realistic Map Canvas Painter
            Positioned.fill(
              child: CustomPaint(
                painter: _JakartaMapPainter(),
              ),
            ),

            // Radar Pulse around Location Marker
            Center(
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    width: 60 + (_pulseController.value * 30),
                    height: 60 + (_pulseController.value * 30),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF0284C7).withValues(
                        alpha: (1.0 - _pulseController.value) * 0.28,
                      ),
                      border: Border.all(
                        color: const Color(0xFF0284C7).withValues(
                          alpha: (1.0 - _pulseController.value) * 0.5,
                        ),
                        width: 1.5,
                      ),
                    ),
                  );
                },
              ),
            ),

            // Center Pin Marker with Label Pill
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Pill Tag: • Lokasi Terdeteksi
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1F000000),
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.circle,
                          size: 7,
                          color: Color(0xFF059669),
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Lokasi Terdeteksi',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Map Pin Marker Icon
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: Color(0xFF0284C7),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.home_filled,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
              ),
            ),

            // Bottom Left Badge: Akurat hingga 3 meter
            Positioned(
              bottom: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.my_location_rounded,
                      size: 14,
                      color: Color(0xFF059669),
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Akurat hingga 3 meter',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Right Fullscreen Action Button
            Positioned(
              bottom: 12,
              right: 12,
              child: InkWell(
                onTap: widget.onFullscreenTap,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.95),
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.fullscreen_rounded,
                      size: 19,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom Canvas Painter to render realistic map aesthetics
class _JakartaMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Land background
    final bgPaint = Paint()..color = const Color(0xFFF1F5F9);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // 2. Green areas (Parks & Golf)
    final greenPaint = Paint()
      ..color = const Color(0xFFD1FAE5)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.18, size.height * 0.15, 60, 45),
        const Radius.circular(16),
      ),
      greenPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.65, size.height * 0.55, 75, 50),
        const Radius.circular(20),
      ),
      greenPaint,
    );

    // 3. Water body / River
    final waterPaint = Paint()
      ..color = const Color(0xFFBAE6FD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    final riverPath = Path();
    riverPath.moveTo(size.width * 0.05, 0);
    riverPath.quadraticBezierTo(
      size.width * 0.35,
      size.height * 0.45,
      size.width * 0.55,
      size.height * 0.8,
    );
    riverPath.quadraticBezierTo(
      size.width * 0.65,
      size.height * 0.95,
      size.width * 0.9,
      size.height,
    );
    canvas.drawPath(riverPath, waterPaint);

    // 4. Secondary streets (Light Gray)
    final secondaryRoadPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;

    // Horizontal grid
    canvas.drawLine(
      Offset(0, size.height * 0.35),
      Offset(size.width, size.height * 0.35),
      secondaryRoadPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.68),
      Offset(size.width, size.height * 0.68),
      secondaryRoadPaint,
    );

    // Vertical grid
    canvas.drawLine(
      Offset(size.width * 0.28, 0),
      Offset(size.width * 0.28, size.height),
      secondaryRoadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.72, 0),
      Offset(size.width * 0.72, size.height),
      secondaryRoadPaint,
    );

    // 5. Major Arterial Avenues (Orange/Yellow Tint)
    final majorRoadPaint = Paint()
      ..color = const Color(0xFFFDE68A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7;

    final majorRoadBorder = Paint()
      ..color = const Color(0xFFFCD34D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.5;

    final mainPath = Path();
    mainPath.moveTo(0, size.height * 0.52);
    mainPath.quadraticBezierTo(
      size.width * 0.45,
      size.height * 0.48,
      size.width,
      size.height * 0.25,
    );
    canvas.drawPath(mainPath, majorRoadBorder);
    canvas.drawPath(mainPath, majorRoadPaint);

    // 6. Text Labels (Landmarks)
    _drawLabel(canvas, "Jakarta Selatan", Offset(size.width * 0.45, size.height * 0.12), isCity: true);
    _drawLabel(canvas, "Kebayoran Baru", Offset(size.width * 0.18, size.height * 0.72));
    _drawLabel(canvas, "Blok M Plaza", Offset(size.width * 0.68, size.height * 0.42));
  }

  void _drawLabel(Canvas canvas, String text, Offset position, {bool isCity = false}) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: isCity ? const Color(0xFF1E293B) : const Color(0xFF64748B),
          fontSize: isCity ? 12 : 9.5,
          fontWeight: isCity ? FontWeight.w800 : FontWeight.w600,
          letterSpacing: isCity ? 0.4 : 0.1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(canvas, position);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
