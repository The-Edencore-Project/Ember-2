import 'dart:math';
import 'package:flutter/material.dart';
import 'feelings.dart';

class EmberFace extends StatefulWidget {
  final EmberEngine engine;
  final double time;
  final double touchGlow;
  final double touchFlinch;
  final Offset? touchPos;
  const EmberFace({
    super.key,
    required this.engine,
    required this.time,
    this.touchGlow = 0,
    this.touchFlinch = 0,
    this.touchPos,
  });

  @override
  State<EmberFace> createState() => _EmberFaceState();
}

class _EmberFaceState extends State<EmberFace> {
  List<Color> _gradient() {
    final t = widget.engine.warmth;
    final mood = widget.engine.mood;
    if (widget.engine.isDead) return [const Color(0xFF2A2030), const Color(0xFF1A1520)];
    if (mood == 'terrified' || mood == 'anxious') return [const Color(0xFFFF6060), const Color(0xFFFF9060)];
    if (mood == 'overheated') return [const Color(0xFFFF4040), const Color(0xFFFF8020)];
    if (mood == 'playful') return [const Color(0xFFFFB020), const Color(0xFFFFFF60)];
    if (mood == 'sad' || mood == 'sleepy') return [const Color(0xFF605080), const Color(0xFF9080B0)];
    if (t < 0.35) return [const Color(0xFF504080), const Color(0xFF80B0B0)];
    if (t > 0.65) return [const Color(0xFFFF8020), const Color(0xFFFFD040)];
    return [const Color(0xFFFF9040), const Color(0xFFFFC060)];
  }

  Widget _eyes() {
    final e = widget.engine;
    final mood = e.mood;
    final isDead = e.isDead;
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
      default:
        return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _circle(eyeColor, 4),
          const SizedBox(width: 14),
          _circle(eyeColor, 4),
        ]);
    }
  }

  Widget _dot(Color c, double s) => Container(
      width: s,
      height: s,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle));
  Widget _circle(Color c, double s) => Container(
      width: s,
      height: s,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle));
  Widget _line(Color c, {required double width, required double height}) =>
      Container(width: width, height: height, color: c);
  Widget _wink(Color c) =>
      SizedBox(width: 8, height: 4, child: CustomPaint(painter: _WinkPainter(c)));

  Widget _mouth() {
    final mood = widget.engine.mood;
    if (widget.engine.isDead) return const SizedBox.shrink();
    return SizedBox(
      width: 24,
      height: 10,
      child: CustomPaint(
        painter: _MouthPainter(mood: mood, color: Colors.black54),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.engine;

    // Breath: slower and shallower when tired, faster when energetic.
    final breathRate = (0.8 + e.energy * 0.9).clamp(0.5, 1.8);
    final breathAmp = 0.02 + e.energy * 0.045;
    final breath = 1.0 + sin(widget.time * breathRate * 2.0) * breathAmp;

    // Flicker: sharp when glitching.
    final flickerAmp = e.glitchTimer > 0 ? 0.09 : 0.018;
    final flicker = 1.0 + sin(widget.time * 13.0) * flickerAmp;

    // Touch glow: she swells slightly when noticed.
    final glowScale = 1.0 + widget.touchGlow * 0.07;
    final totalScale = breath * flicker * glowScale;

    // Flinch: shake when touched while holding a grudge.
    final flinchX = widget.touchFlinch > 0
        ? sin(widget.time * 42.0) * widget.touchFlinch * 4.0
        : 0.0;

    // Lean: drift toward the touch when she trusts you.
    final leanX = widget.touchPos != null &&
            e.warmth > 0.55 &&
            widget.touchFlinch <= 0
        ? (widget.touchPos!.dx - 0.5) * 6.0
        : 0.0;

    // Dim when hungry; husk when dead.
    final opacity =
        e.isDead ? 0.35 : (0.55 + e.energy * 0.45).clamp(0.55, 1.0);

    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(flinchX + leanX, 0),
        child: Transform.scale(
          scale: totalScale,
          child: CustomPaint(
            painter: _FlamePainter(gradient: _gradient()),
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
    final rect = Rect.fromLTWH(0, 0, w, h);

    final glowPaint = Paint()
      ..color = gradient.last.withOpacity(0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22);

    final path = Path();
    path.moveTo(w * 0.5, h * 0.08);
    path.cubicTo(w * 0.72, h * 0.22, w * 0.85, h * 0.52, w * 0.78, h * 0.75);
    path.cubicTo(w * 0.68, h * 0.92, w * 0.32, h * 0.92, w * 0.22, h * 0.75);
    path.cubicTo(w * 0.15, h * 0.52, w * 0.28, h * 0.22, w * 0.5, h * 0.08);
    path.close();

    canvas.drawPath(path.shift(const Offset(0, 2)), glowPaint);

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: gradient,
      ).createShader(rect);
    canvas.drawPath(path, paint);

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
        path.moveTo(2, y + 2);
        path.quadraticBezierTo(size.width / 2, y + 5, size.width - 2, y + 2);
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