import 'dart:math';
import 'package:flutter/material.dart';
import 'feelings.dart';

class EmberFace extends StatefulWidget {
  final EmberEngine engine;
  final double time;
  const EmberFace({super.key, required this.engine, required this.time});

  @override
  State<EmberFace> createState() => _EmberFaceState();
}

class _EmberFaceState extends State<EmberFace>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  // Breathing pulse — subtle gentle glow
  double _breath() => 0.92 + _anim.value * 0.08;

  // Pick gradient based on mood + warmth
  List<Color> _gradient() {
    final t = widget.engine.warmth;
    final mood = widget.engine.mood;
    final isDead = widget.engine.isDead;

    if (isDead) return [const Color(0xFF2A2030), const Color(0xFF1A1520)];

    if (mood == 'terrified' || mood == 'anxious') {
      return [const Color(0xFFFF6060), const Color(0xFFFF9060)];
    }
    if (mood == 'overheated') {
      return [const Color(0xFFFF4040), const Color(0xFFFF8020)];
    }
    if (mood == 'playful') {
      return [const Color(0xFFFFB020), const Color(0xFFFFFF60)];
    }
    if (mood == 'sad' || mood == 'sleepy') {
      return [const Color(0xFF605080), const Color(0xFF9080B0)];
    }
    // Cooled/soothed — violet-teal
    if (t < 0.35) {
      return [const Color(0xFF504080), const Color(0xFF80B0B0)];
    }
    // Warm — gold/orange
    if (t > 0.65) {
      return [const Color(0xFFFF8020), const Color(0xFFFFD040)];
    }
    // Balanced — gentle amber
    return [const Color(0xFFFF9040), const Color(0xFFFFC060)];
  }

  // Eye shape based on mood
  Widget _eyes() {
    final mood = widget.engine.mood;
    final isDead = widget.engine.isDead;
    final eyeColor = isDead ? const Color(0xFF504858) : Colors.black87;

    if (isDead) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [_dot(eyeColor, 3), const SizedBox(width: 14), _dot(eyeColor, 3)],
      );
    }

    switch (mood) {
      case 'sleepy':
        return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _line(eyeColor, width: 10, height: 2),
          const SizedBox(width: 14),
          _line(eyeColor, width: 10, height: 2),
        ]);
      case 'terrified':
        return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _circle(eyeColor, 6),
          const SizedBox(width: 14),
          _circle(eyeColor, 6),
        ]);
      case 'playful':
        return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _wink(eyeColor),
          const SizedBox(width: 14),
          _circle(eyeColor, 4),
        ]);
      case 'anxious':
        return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _circle(eyeColor, 4),
          const SizedBox(width: 14),
          _circle(eyeColor, 4),
        ]);
      default:
        return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _circle(eyeColor, 4),
          const SizedBox(width: 14),
          _circle(eyeColor, 4),
        ]);
    }
  }

  Widget _dot(Color c, double s) => Container(width: s, height: s, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
  Widget _circle(Color c, double s) => Container(width: s, height: s, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
  Widget _line(Color c, {required double width, required double height}) => Container(width: width, height: height, color: c);
  Widget _wink(Color c) => SizedBox(width: 8, height: 4, child: CustomPaint(painter: _WinkPainter(c)));

  @override
  Widget build(BuildContext context) {
    final breath = _breath();
    final gradient = _gradient();
    final flicker = sin(widget.time * 1.5) * 0.02 + 1.0;

    return ScaleTransition(
      scale: _anim.drive(Tween<double>(begin: 0.97, end: 1.03).chain(CurveTween(curve: Curves.easeInOut))),
      child: Transform.scale(
        scale: breath * flicker,
        child: CustomPaint(
          painter: _FlamePainter(gradient: gradient),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 45),
              _eyes(),
              const SizedBox(height: 8),
              _mouth(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mouth() {
    final mood = widget.engine.mood;
    final isDead = widget.engine.isDead;
    final mouthColor = isDead ? const Color(0xFF504858) : Colors.black54;

    if (isDead) return const SizedBox.shrink();

    return SizedBox(
      width: 24,
      height: 10,
      child: CustomPaint(
        painter: _MouthPainter(mood: mood, color: mouthColor),
      ),
    );
  }
}

class _FlamePainter extends CustomPainter {
  final List<Color> gradient;
  _FlamePainter({required this.gradient});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final center = Offset(w / 2, h * 0.55);
    final rect = Rect.fromLTWH(0, 0, w, h);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: gradient,
      ).createShader(rect);

    final path = Path();
    path.moveTo(w * 0.5, 0);
    path.cubicTo(w * 0.75, h * 0.20, w * 0.90, h * 0.55, w * 0.80, h * 0.80);
    path.cubicTo(w * 0.70, h * 0.95, w * 0.30, h * 0.95, w * 0.20, h * 0.80);
    path.cubicTo(w * 0.10, h * 0.55, w * 0.25, h * 0.20, w * 0.5, 0);
    path.close();

    final glowPaint = Paint()
      ..color = gradient.last.withOpacity(0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22);
    canvas.drawPath(path.shift(const Offset(0, 2)), glowPaint);
    canvas.drawPath(path, paint);

    // Inner highlight
    final highlightPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, 0.4),
        radius: 0.45,
        colors: [gradient.last.withOpacity(0.55), Colors.transparent],
      ).createShader(rect);
    canvas.drawPath(path, highlightPaint);
  }

  @override
  bool shouldRepaint(_) => true;
}

class _MouthPainter extends CustomPainter {
  final String mood;
  final Color color;
  _MouthPainter({required this.mood, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final path = Path();
    final y = size.height / 2;

    switch (mood) {
      case 'playful':
      case 'happy':
        path.moveTo(0, y + 2);
        path.quadraticBezierTo(size.width / 2, y + 6, size.width, y + 2);
        break;
      case 'sad':
        path.moveTo(0, y - 2);
        path.quadraticBezierTo(size.width / 2, y + 2, size.width, y - 2);
        break;
      case 'sleepy':
        path.moveTo(6, y);
        path.quadraticBezierTo(size.width / 2, y + 2, size.width - 6, y);
        break;
      case 'terrified':
        path.addOval(Rect.fromLTWH(8, y - 2, 8, 4));
        paint.style = PaintingStyle.fill;
        break;
      default:
        path.moveTo(4, y);
        path.lineTo(size.width - 4, y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_) => true;
}

class _WinkPainter extends CustomPainter {
  final Color color;
  _WinkPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final path = Path();
    path.moveTo(0, size.height);
    path.quadraticBezierTo(size.width / 2, 0, size.width, size.height);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_) => false;
}
