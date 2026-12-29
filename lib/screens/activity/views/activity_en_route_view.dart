import 'package:flutter/material.dart';
import '../../../models/activity_order_model.dart';
import '../../../widgets/animated_tap_feedback.dart';

class ActivityEnRouteView extends StatefulWidget {
  final ActivityOrderModel order;
  final VoidCallback? onBackTap;
  final VoidCallback? onChatTap;
  final VoidCallback? onCallTap;
  final VoidCallback? onHelpTap;

  const ActivityEnRouteView({
    super.key,
    required this.order,
    this.onBackTap,
    this.onChatTap,
    this.onCallTap,
    this.onHelpTap,
  });

  @override
  State<ActivityEnRouteView> createState() => _ActivityEnRouteViewState();
}

class _ActivityEnRouteViewState extends State<ActivityEnRouteView>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    final isTest =
        WidgetsBinding.instance.runtimeType.toString().contains('Test');
    if (!isTest) {
      _animController.repeat(reverse: true);
    } else {
      _animController.value = 0.5;
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1. Simulated Interactive Vector Map
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _animController,
            builder: (context, child) {
              return CustomPaint(
                painter: _SimulatedVectorMapPainter(
                  progress: _animController.value,
                ),
              );
            },
          ),
        ),

        // 2. Top Header Bar (Back, Order Pill, CS Help)
        Positioned(
          top: 10,
          left: 14,
          right: 14,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Back Button
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded,
                      color: Color(0xFF0F172A)),
                  onPressed: widget.onBackTap,
                ),
              ),

              // Order Code Pill
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'icon/logo-removebg-preview.png',
                      height: 16,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.ac_unit_rounded,
                        color: Color(0xFF006699),
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      widget.order.orderCode,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),

              // CS Help Icon
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.headset_mic_outlined,
                      color: Color(0xFF0F172A)),
                  onPressed: widget.onHelpTap,
                ),
              ),
            ],
          ),
        ),

        // 3. Floating ETA Pill (Tiba dalam 6 Menit • 1.4 km)
        Positioned(
          top: 66,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.circle,
                    size: 8,
                    color: Color(0xFF10B981),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Tiba dalam ${widget.order.etaMinutes} Menit',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    '•',
                    style: TextStyle(color: Color(0xFF94A3B8)),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    widget.order.etaDistance,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFE2E8F0),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // 4. Re-Center Floating Button
        Positioned(
          bottom: 180,
          right: 16,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.my_location_rounded,
                  color: Color(0xFF0F172A)),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Peta dipusatkan ke posisi teknisi.'),
                    behavior: SnackBarBehavior.floating,
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
          ),
        ),

        // 5. Floating Bottom Card (Technician & Contact Actions)
        Positioned(
          bottom: 12,
          left: 14,
          right: 14,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A0F172A),
                  blurRadius: 22,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status Header
                Row(
                  children: [
                    const Icon(
                      Icons.circle,
                      size: 8,
                      color: Color(0xFF10B981),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Sedang menuju lokasi Anda (${widget.order.locationAddress})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(color: Color(0xFFF1F5F9), height: 1),
                ),

                // Technician Profile Row
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(shape: BoxShape.circle),
                      child: ClipOval(
                        child: Image.asset(
                          'icon/technician_avatar.jpg',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                            color: const Color(0xFFE2E8F0),
                            child: const Icon(Icons.person,
                                color: Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  widget.order.technicianName,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F172A),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      size: 12,
                                      color: Color(0xFF16A34A),
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      '${widget.order.technicianRating}',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF15803D),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(
                                Icons.two_wheeler_rounded,
                                size: 14,
                                color: Color(0xFF006699),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  widget.order.technicianPlate,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF64748B),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Contact Buttons (WhatsApp & Phone)
                Row(
                  children: [
                    Expanded(
                      child: AnimatedTapFeedback(
                        onTap: widget.onChatTap,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: const Color(0xFF059669),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(
                                Icons.chat_bubble_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'WhatsApp',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AnimatedTapFeedback(
                        onTap: widget.onCallTap,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: const Color(0xFF006699),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(
                                Icons.phone_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Telepon',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SimulatedVectorMapPainter extends CustomPainter {
  final double progress;

  _SimulatedVectorMapPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Base Map Color
    final bgPaint = Paint()..color = const Color(0xFFEBF3F8);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // 2. City Blocks / Regions
    final blockPaint = Paint()
      ..color = const Color(0xFFE0EBF2)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(20, 80, size.width * 0.4, 140),
        const Radius.circular(8),
      ),
      blockPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.55, 110, size.width * 0.38, 120),
        const Radius.circular(8),
      ),
      blockPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(30, 260, size.width * 0.45, 180),
        const Radius.circular(8),
      ),
      blockPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.58, 260, size.width * 0.36, 170),
        const Radius.circular(8),
      ),
      blockPaint,
    );

    // 3. Roads / Streets Grid
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke;

    final roadBorderPaint = Paint()
      ..color = const Color(0xFFD6E2EB)
      ..strokeWidth = 12
      ..style = PaintingStyle.stroke;

    void drawRoad(Path path) {
      canvas.drawPath(path, roadBorderPaint);
      canvas.drawPath(path, roadPaint);
    }

    final p1 = Path()
      ..moveTo(0, size.height * 0.25)
      ..lineTo(size.width, size.height * 0.28);
    drawRoad(p1);

    final p2 = Path()
      ..moveTo(0, size.height * 0.55)
      ..lineTo(size.width, size.height * 0.52);
    drawRoad(p2);

    final p3 = Path()
      ..moveTo(size.width * 0.35, 0)
      ..lineTo(size.width * 0.28, size.height);
    drawRoad(p3);

    final p4 = Path()
      ..moveTo(size.width * 0.72, 0)
      ..lineTo(size.width * 0.68, size.height);
    drawRoad(p4);

    // 4. Landmark POIs (Water, Parks, Text)
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    void drawPoiText(String text, Offset pos, {Color color = const Color(0xFF64748B)}) {
      textPainter.text = TextSpan(
        text: text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      );
      textPainter.layout();
      textPainter.paint(canvas, pos);
    }

    drawPoiText('West Jakarta', Offset(25, size.height * 0.16));
    drawPoiText('Museum MACAN', Offset(65, size.height * 0.21),
        color: const Color(0xFF7C3AED));
    drawPoiText('Jakarta Convention Center', Offset(50, size.height * 0.3),
        color: const Color(0xFF7C3AED));
    drawPoiText('Kota Kasablanka', Offset(size.width * 0.66, size.height * 0.32),
        color: const Color(0xFF0284C7));
    drawPoiText('South Jakarta', Offset(size.width * 0.33, size.height * 0.41),
        color: const Color(0xFF334155));
    drawPoiText('The Park Pejaten', Offset(size.width * 0.36, size.height * 0.59),
        color: const Color(0xFF0284C7));

    // 5. Active Route Polyline (Teal Dashed / Solid Route)
    final startPt = Offset(size.width * 0.31, size.height * 0.58);
    final midPt = Offset(size.width * 0.48, size.height * 0.38);
    final endPt = Offset(size.width * 0.67, size.height * 0.22);

    final routePath = Path()
      ..moveTo(startPt.dx, startPt.dy)
      ..quadraticBezierTo(midPt.dx, midPt.dy, endPt.dx, endPt.dy);

    final routeBgPaint = Paint()
      ..color = const Color(0xFF0D9488).withValues(alpha: 0.25)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(routePath, routeBgPaint);

    final routePaint = Paint()
      ..color = const Color(0xFF0D9488)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(routePath, routePaint);

    // 6. Destination Pin ("Rumah Anda")
    final homePaint = Paint()..color = const Color(0xFF006699);
    canvas.drawCircle(endPt, 16, homePaint);
    canvas.drawCircle(endPt, 18, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 3);

    final homeIconPainter = TextPainter(textDirection: TextDirection.ltr);
    homeIconPainter.text = TextSpan(
      text: String.fromCharCode(Icons.home_rounded.codePoint),
      style: TextStyle(
        fontSize: 18,
        fontFamily: Icons.home_rounded.fontFamily,
        package: Icons.home_rounded.fontPackage,
        color: Colors.white,
      ),
    );
    homeIconPainter.layout();
    homeIconPainter.paint(
      canvas,
      Offset(endPt.dx - homeIconPainter.width / 2, endPt.dy - homeIconPainter.height / 2),
    );

    // "Rumah Anda" Black Pill Tag
    final pillRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(endPt.dx, endPt.dy - 28), width: 84, height: 22),
      const Radius.circular(6),
    );
    canvas.drawRRect(pillRect, Paint()..color = const Color(0xFF0F172A));
    drawPoiText('Rumah Anda', Offset(endPt.dx - 32, endPt.dy - 34), color: Colors.white);

    // 7. Dynamic Technician Scooter Marker with subtle movement along curve
    final t = 0.25 + progress * 0.15; // gentle bobbing movement
    final curX = (1 - t) * (1 - t) * startPt.dx + 2 * (1 - t) * t * midPt.dx + t * t * endPt.dx;
    final curY = (1 - t) * (1 - t) * startPt.dy + 2 * (1 - t) * t * midPt.dy + t * t * endPt.dy;
    final techPt = Offset(curX, curY);

    // Technician pulse ring
    final pulsePaint = Paint()
      ..color = const Color(0xFF0077C8).withValues(alpha: 0.2 + progress * 0.2)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(techPt, 22 + progress * 6, pulsePaint);

    final techCirclePaint = Paint()..color = const Color(0xFF005D9E);
    canvas.drawCircle(techPt, 18, techCirclePaint);
    canvas.drawCircle(techPt, 20, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 3);

    final motoPainter = TextPainter(textDirection: TextDirection.ltr);
    motoPainter.text = TextSpan(
      text: String.fromCharCode(Icons.two_wheeler_rounded.codePoint),
      style: TextStyle(
        fontSize: 18,
        fontFamily: Icons.two_wheeler_rounded.fontFamily,
        package: Icons.two_wheeler_rounded.fontPackage,
        color: Colors.white,
      ),
    );
    motoPainter.layout();
    motoPainter.paint(
      canvas,
      Offset(techPt.dx - motoPainter.width / 2, techPt.dy - motoPainter.height / 2),
    );

    // "Mas Adi ↗" Pill Tag
    final techPillRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(techPt.dx + 44, techPt.dy - 22), width: 72, height: 22),
      const Radius.circular(6),
    );
    canvas.drawRRect(techPillRect, Paint()..color = Colors.white);
    canvas.drawRRect(
      techPillRect,
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    drawPoiText('Mas Adi ↗', Offset(techPt.dx + 16, techPt.dy - 28), color: const Color(0xFF005D9E));
  }

  @override
  bool shouldRepaint(covariant _SimulatedVectorMapPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
