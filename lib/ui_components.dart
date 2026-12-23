import 'package:flutter/material.dart';

class SpeechBubble extends StatelessWidget {
  final String text;
  const SpeechBubble({super.key, required this.text});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(size: const Size(10, 16), painter: _TailPainter()),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1428),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF2A1838)),
                boxShadow: const [
                  BoxShadow(color: Colors.black54, blurRadius: 12, offset: Offset(0, 4))
                ],
              ),
              child: Text(
                text,
                style: const TextStyle(
                  color: Color(0xFFE0D0E0),
                  fontSize: 13,
                  height: 1.4,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
        ],
      );
}

class _TailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1E1428)
      ..style = PaintingStyle.fill;
    canvas.drawPath(
      Path()
        ..moveTo(size.width, 0)
        ..lineTo(0, size.height / 2)
        ..lineTo(size.width, size.height)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(_) => false;
}

class Meter extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  const Meter({super.key, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox(
          width: 84,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF7A6878),
                fontSize: 14,
                letterSpacing: 0.8,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              color: const Color(0xFF1A1024),
              borderRadius: BorderRadius.circular(4),
            ),
            clipBehavior: Clip.antiAlias,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: value.clamp(0.0, 1.0),
                child: Container(color: color),
              ),
            ),
          ),
        ),
      ]);
}

class PillButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const PillButton({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFF2A1838)),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFFB0A0C0),
              fontSize: 13,
              letterSpacing: 1.0,
              fontFamily: 'monospace',
            ),
          ),
        ),
      );
}
