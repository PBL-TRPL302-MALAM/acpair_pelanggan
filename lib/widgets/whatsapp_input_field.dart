import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';

class WhatsAppInputField extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  const WhatsAppInputField({
    super.key,
    required this.controller,
    this.onChanged,
  });

  @override
  State<WhatsAppInputField> createState() => _WhatsAppInputFieldState();
}

class _WhatsAppInputFieldState extends State<WhatsAppInputField> {
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isFocused ? AppColors.primaryBlue : Colors.transparent,
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // WhatsApp Vector Icon
          const _WhatsAppVectorIcon(size: 26),
          const SizedBox(width: 12),

          // Vertical Divider |
          Container(
            height: 28,
            width: 1.5,
            color: const Color(0xFFCBD5E1),
          ),
          const SizedBox(width: 12),

          // Prefix +62
          const Text(
            '+62',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E293B),
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(width: 10),

          // Editable Phone Number Field
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focusNode,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9\-]')),
                _PhoneNumberFormatter(),
              ],
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
                letterSpacing: 0.5,
              ),
              cursorColor: AppColors.primaryBlue,
              decoration: const InputDecoration(
                hintText: '812-8823-9014',
                hintStyle: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF94A3B8),
                  letterSpacing: 0.5,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 14),
              ),
              onChanged: widget.onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom Auto Formatter untuk nomor telepon (misal: 812-8823-9014)
class _PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String text = newValue.text.replaceAll('-', '');
    if (text.length > 13) {
      text = text.substring(0, 13);
    }

    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      if (i == 3 || i == 7 || i == 11) {
        buffer.write('-');
      }
      buffer.write(text[i]);
    }

    final String formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Precise WhatsApp Vector Outline Icon
class _WhatsAppVectorIcon extends StatelessWidget {
  final double size;
  const _WhatsAppVectorIcon({required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _WhatsAppPainter(),
    );
  }
}

class _WhatsAppPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.fill;

    final center = Offset(size.width / 2, size.height / 2 - 1);
    final radius = size.width * 0.42;

    // Draw speech bubble path with tail on bottom left
    final path = Path();
    path.addArc(
      Rect.fromCircle(center: center, radius: radius),
      0.65 * 3.14159,
      1.75 * 3.14159,
    );
    // Tail at bottom left
    path.lineTo(size.width * 0.16, size.height * 0.88);
    path.lineTo(size.width * 0.32, size.height * 0.78);
    canvas.drawPath(path, strokePaint);

    // Inner phone receiver shape
    final phonePath = Path();
    phonePath.moveTo(size.width * 0.36, size.height * 0.34);
    phonePath.cubicTo(
      size.width * 0.33, size.height * 0.38,
      size.width * 0.33, size.height * 0.45,
      size.width * 0.42, size.height * 0.55,
    );
    phonePath.cubicTo(
      size.width * 0.52, size.height * 0.65,
      size.width * 0.60, size.height * 0.65,
      size.width * 0.64, size.height * 0.61,
    );
    phonePath.lineTo(size.width * 0.58, size.height * 0.54);
    phonePath.lineTo(size.width * 0.53, size.height * 0.57);
    phonePath.cubicTo(
      size.width * 0.48, size.height * 0.52,
      size.width * 0.45, size.height * 0.49,
      size.width * 0.42, size.height * 0.43,
    );
    phonePath.lineTo(size.width * 0.45, size.height * 0.40);
    phonePath.close();

    canvas.drawPath(phonePath, fillPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
