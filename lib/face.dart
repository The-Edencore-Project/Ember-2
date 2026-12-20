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

    // Color matrix: temperature hue/saturation, energy brightness, death grayscale
    final filterMatrix = _buildColorMatrix(s);
    final opacity = s.isDead ? 0.2 : (s.energy < 0.1 ? 0.3 : 1.0);

    return Opacity(
      opacity: opacity,
      child: ColorFiltered(
        colorFilter: ColorFilter.matrix(filterMatrix),
        child: CustomPaint(
          painter: _FlamePainter(engine: s, time: time),
          size: const Size(200, 300),
        ),
      ),
    );
  }

  List<double> _buildColorMatrix(EmberEngine s) {
    // 1. Brightness
    double brightness = s.isDead ? 0.1 : (0.6 + s.energy * 0.4);
    if (s.mood == "terrified") brightness *= 0.5;
    brightness += s.tapRhythm * 0.2;

    // 2. Saturation from temperature
    double sat = 1.0 + (s.temperature * 0.5);

    // 3. Hue shift from temperature (-60 to +60 deg) approximated via RGB channel rotation/blend
    // Simpler reliable approach: channel weights shifted by temperature
    double temp = s.temperature; // 0 cold -> blue, 1 hot -> red
    double rBoost = 1.0 + (temp - 0.5) * 0.6;
    double gBoost = 1.0 - (temp - 0.5).abs() * 0.3;
    double bBoost = 1.0 - (temp - 0.5) * 0.6;

    // Grayscale for dead
    if (s.isDead) {
      return [
        0.33, 0.33, 0.33, 0, 0,
        0.33, 0.33, 0.33, 0, 0,
        0.33, 0.33, 0.33, 0, 0,
        0, 0, 0, 1, 0,
      ];
    }

    // Combine saturation + brightness + temperature tint
    double invSat = 1.0 - sat;
    double r = (invSat * 0.213 + sat) * brightness * rBoost;
    double g = (invSat * 0.715 + sat) * brightness * gBoost;
    double b = (invSat * 0.072 + sat) * brightness * bBoost;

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

  @override
  void paint(Canvas canvas, Size size) {
    final s = engine;
    final scaleX = size.width / 100.0;
    final scaleY = size.height / 150.0;

    // Base transforms from state
    double sX = (0.8 + s.warmth * 0.2) * s.growthBaseScale;
    double sY = (0.6 + s.energy * 0.4) * s.growthBaseScale;
    double droop = s.energy < 0.3 ? 10.0 : 0.0;
    double jitterX = 0.0;
    double jitterY = 0.0;

    if (s.mood == "anxious" || s.mood == "overheated" || s.mood == "terrified") {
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
      double p = 1.0 - (s.reliefTimer / 2.0); // 0 to 1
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

    // Glitch
    if (s.glitchTimer > 0) {
      jitterX += (sin(time * 90) * 3.0);
      jitterY += (cos(time * 80) * 2.0);
    }

    // Breath flicker
    double breath = 1.0 + sin(time * 2.0) * 0.02;

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(sX * breath, sY * breath);
    canvas.translate(jitterX - 50.0, droop + jitterY - 75.0);
    canvas.scale(scaleX, scaleY);

    // Flame Body
    final flamePath = Path()
      ..moveTo(50, 145)
      ..cubicTo(15, 145, 5, 110, 20, 75)
      ..cubicTo(30, 50, 45, 40, 50, 10)
      ..cubicTo(55, 30, 60, 20, 70, 40)
      ..cubicTo(85, 65, 90, 110, 50, 145)
      ..close();

    final rect = const Rect.fromLTWH(0, 0, 100, 150);
    final gradient = const RadialGradient(
      center: Alignment(0.0, 0.6),
      radius: 0.8,
      colors: [
        Color(0xFFFFFFFF),
        Color(0xFFFFCC00),
        Color(0xFFFF4500),
        Color(0xFFD91C5C),
      ],
      stops: [0.0, 0.3, 0.6, 1.0],
    );

    final bodyPaint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.fill;

    if (s.isDead) {
      bodyPaint.color = const Color(0xFF222222);
      bodyPaint.shader = null;
    }

    canvas.drawPath(flamePath, bodyPaint);

    // Face
    final faceColor = Paint()
      ..color = const Color(0xFF2A1200)
      ..style = PaintingStyle.fill;

    if (!s.isDead) {
      // Eyes
      double eyeScale = 1.0;
      if (s.mood == "sad" || s.mood == "sleepy") eyeScale = 0.6;
      if (s.mood == "playful") eyeScale = 1.2;
      if (s.mood == "anxious" || s.mood == "overheated" || s.mood == "terrified") {
        eyeScale = 1.5;
      }

      double eyeScaleY = eyeScale;
      if (s.isBlinking && s.mood != "terrified") {
        eyeScaleY = 0.1;
      }

      _drawOvalEye(canvas, 38, 95, 4 * eyeScale, 4 * eyeScaleY, faceColor);
      _drawOvalEye(canvas, 62, 95, 4 * eyeScale, 4 * eyeScaleY, faceColor);

      // Mouth
      final mouthPaint = Paint()
        ..color = const Color(0xFF2A1200)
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
        // neutral
        mouthPath
          ..moveTo(42, 110)
          ..quadraticBezierTo(50, 112, 58, 110);
      }

      canvas.drawPath(mouthPath, mouthPaint);
    } else {
      // Dead flat mouth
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