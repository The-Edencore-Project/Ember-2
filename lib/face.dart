import 'dart:math';
import 'package:flutter/material.dart';
import 'feelings.dart';

class EmberFace extends StatelessWidget {
  final EmberEngine engine;
  final double time;

  const EmberFace({
    super.key,
    required this.engine,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    final s = engine;
    final opacity = s.isDead ? 0.2 : (s.energy < 0.1 ? 0.3 : 1.0);

    double brightness = s.isDead ? 0.1 : (0.6 + s.energy * 0.4);
    if (s.mood == "terrified") brightness *= 0.5;
    brightness += s.tapRhythm * 0.2;

    final matrix = _buildMatrix(s, brightness);

    return Opacity(
      opacity: opacity,
      child: ColorFiltered(
        colorFilter: ColorFilter.matrix(matrix),
        child: CustomPaint(
          painter: _FlamePainter(engine: s, time: time),
          size: const Size(200, 300),
        ),
      ),
    );
  }

  List<double> _buildMatrix(EmberEngine s, double brightness) {
    if (s.isDead) {
      return const [
        0.33, 0.33, 0.33, 0, 0,
        0.33, 0.33, 0.33, 0, 0,
        0.33, 0.33, 0.33, 0, 0,
        0, 0, 0, 1, 0,
      ];
    }

    final sat = 1.0 + s.temperature * 0.25;
    final invSat = 1.0 - sat;

    final r = (invSat * 0.213 + sat) * brightness;
    final g = (invSat * 0.715 + sat) * brightness;
    final b = (invSat * 0.072 + sat) * brightness;

    return [
      r, 0, 0, 0, 0,
      0, g, 0, 0, 0,
      0, 0, b, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }
}

class _FlamePainter extends CustomPainter {
  final EmberEngine engine;
  final double time;

  _FlamePainter({required this.engine, required this.time});

  Color _lerpColor(Color a, Color b, double t) =>
      Color.lerp(a, b, t.clamp(0.0, 1.0))!;

  @override
  void paint(Canvas canvas, Size size) {
    final s = engine;
    final scaleX = size.width / 100.0;
    final scaleY = size.height / 150.0;

    double sX = (0.8 + s.warmth * 0.2) * s.growthBaseScale;
    double sY = (0.6 + s.energy * 0.4) * s.growthBaseScale;
    double droop = s.energy < 0.3 ? 10.0 : 0.0;
    double jitterX = 0.0;
    double jitterY = 0.0;

    if (s.mood == "anxious" ||
        s.mood == "overheated" ||
        s.mood == "terrified") {
      jitterX = (sin(time * 25) * 4) * (1 + s.tapRhythm);
      sX *= 0.8;
    }
    if (s.mood == "overheated") sY *= 1.2;
    if (s.mood == "sleepy") {
      sY *= 0.8;
      droop = 15.0;
    }
    if (s.mood == "terrified") {
      sY *= 0.6;
      sX *= 0.6;
      droop = 20.0;
    }

    // Relief sigh animation
    if (s.reliefTimer > 0) {
      double p = 1.0 - (s.reliefTimer / 2.0);
      if (p < 0.3) {
        double deflate = 1.0 - (p / 0.3) * 0.15;
        sX *= deflate;
        sY *= deflate;
        droop += (p / 0.3) * 10.0;
      } else {
        double recover = (p - 0.3) / 0.7;
        double val = 0.85 + recover * 0.15;
        sX *= val;
        sY *= val;
        droop += (1.0 - recover) * 10.0;
      }
    }

    if (s.glitchTimer > 0) {
      jitterX += sin(time * 90) * 3.0;
      jitterY += cos(time * 80) * 2.0;
    }

    final breath = 1.0 + sin(time * 2.0) * 0.02;

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(sX * breath, sY * breath);
    canvas.translate(jitterX - 50.0, droop + jitterY - 75.0);
    canvas.scale(scaleX, scaleY);

    final flamePath = Path()
      ..moveTo(50, 145)
      ..cubicTo(15, 145, 5, 110, 20, 75)
      ..cubicTo(30, 50, 45, 40, 50, 10)
      ..cubicTo(55, 30, 60, 20, 70, 40)
      ..cubicTo(85, 65, 90, 110, 50, 145)
      ..close();

    // Temperature palette: 0 = cold blue flame, 0.5 = classic fire, 1 = hot red/white
    const coldCore = Color(0xFFE8F9FF);
    const coldMid = Color(0xFF64B5F6);
    const coldOuter = Color(0xFF1E88E5);
    const coldTip = Color(0xFF0D47A1);

    const warmCore = Color(0xFFFFFFFF);
    const warmMid = Color(0xFFFFCC00);
    const warmOuter = Color(0xFFFF4500);
    const warmTip = Color(0xFFD91C5C);

    const hotCore = Color(0xFFFFFFFF);
    const hotMid = Color(0xFFFFF59D);
    const hotOuter = Color(0xFFFF1744);
    const hotTip = Color(0xFFB71C1C);

    Color cCore, cMid, cOuter, cTip;
    if (s.temperature < 0.5) {
      final t = s.temperature / 0.5;
      cCore = _lerpColor(coldCore, warmCore, t);
      cMid = _lerpColor(coldMid, warmMid, t);
      cOuter = _lerpColor(coldOuter, warmOuter, t);
      cTip = _lerpColor(coldTip, warmTip, t);
    } else {
      final t = (s.temperature - 0.5) / 0.5;
      cCore = _lerpColor(warmCore, hotCore, t);
      cMid = _lerpColor(warmMid, hotMid, t);
      cOuter = _lerpColor(warmOuter, hotOuter, t);
      cTip = _lerpColor(warmTip, hotTip, t);
    }

    final rect = const Rect.fromLTWH(0, 0, 100, 150);
    final gradient = RadialGradient(
      center: const Alignment(0.0, 0.6),
      radius: 0.8,
      colors: [cCore, cMid, cOuter, cTip],
      stops: const [0.0, 0.3, 0.6, 1.0],
    );

    final bodyPaint = Paint()..shader = gradient.createShader(rect);

    if (s.isDead) {
      bodyPaint.shader = null;
      bodyPaint.color = const Color(0xFF222222);
    }

    canvas.drawPath(flamePath, bodyPaint);

    final faceColor = Paint()
      ..color = const Color(0xFF1A0D00)
      ..style = PaintingStyle.fill;

    if (!s.isDead) {
      double eyeScale = 1.0;
      if (s.mood == "sad" || s.mood == "sleepy") eyeScale = 0.6;
      if (s.mood == "playful") eyeScale = 1.2;
      if (s.mood == "anxious" ||
          s.mood == "overheated" ||
          s.mood == "terrified") {
        eyeScale = 1.5;
      }

      double eyeScaleY = eyeScale;
      if (s.isBlinking && s.mood != "terrified") {
        eyeScaleY = 0.1;
      }

      _drawOvalEye(canvas, 38, 95, 4 * eyeScale, 4 * eyeScaleY, faceColor);
      _drawOvalEye(canvas, 62, 95, 4 * eyeScale, 4 * eyeScaleY, faceColor);

      final mouthPaint = Paint()
        ..color = const Color(0xFF1A0D00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;

      final mouthPath = Path();
      if (s.mood == "playful") {
        mouthPath
          ..moveTo(38, 108)
          ..quadraticBezierTo(50, 128, 62, 108);
      } else if (s.mood == "sad") {
        mouthPath
          ..moveTo(42, 114)
          ..quadraticBezierTo(50, 105, 58, 114);
      } else if (s.mood == "terrified") {
        mouthPath
          ..moveTo(42, 115)
          ..quadraticBezierTo(50, 115, 58, 115);
      } else if (s.mood == "anxious") {
        mouthPath
          ..moveTo(45, 112)
          ..quadraticBezierTo(50, 108, 55, 112);
      } else if (s.mood == "overheated") {
        mouthPath
          ..moveTo(40, 115)
          ..quadraticBezierTo(50, 100, 60, 115);
      } else if (s.mood == "sleepy") {
        mouthPath
          ..moveTo(45, 112)
          ..quadraticBezierTo(50, 115, 55, 112);
      } else {
        mouthPath
          ..moveTo(42, 110)
          ..quadraticBezierTo(50, 112, 58, 110);
      }

      canvas.drawPath(mouthPath, mouthPaint);
    } else {
      final deadMouth = Paint()
        ..color = const Color(0xFF111111)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;
      final p = Path()
        ..moveTo(45, 115)
        ..quadraticBezierTo(50, 115, 55, 115);
      canvas.drawPath(p, deadMouth);
    }

    canvas.restore();
  }

  void _drawOvalEye(
      Canvas canvas, double cx, double cy, double rx, double ry, Paint paint) {
    final rect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: rx * 2,
      height: ry * 2,
    );
    canvas.drawOval(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _FlamePainter oldDelegate) => true;
}