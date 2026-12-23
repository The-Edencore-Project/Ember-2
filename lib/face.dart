import 'dart:math';
import 'package:flutter/material.dart';
import 'feelings.dart';

class EmberFace extends StatelessWidget {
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

  String _emoji() {
    final e = engine;
    if (e.isDead) return '🐠';
    if (e.memoryGrudge > 0.6) return '🦀';
    switch (e.mood) {
      case 'playful':
        return '🐙';
      case 'sad':
        return '🦀';
      case 'anxious':
      case 'overheated':
        return '🐡';
      case 'terrified':
        return '🐉';
      case 'sleepy':
        return '🐠';
      default:
        return '🐠';
    }
  }

  Color _aura() {
    final e = engine;
    if (e.isDead) return const Color(0xFF304050);
    switch (e.mood) {
      case 'playful':
        return const Color(0xFF7CFFCB);
      case 'sad':
      case 'sleepy':
        return const Color(0xFF4A78FF);
      case 'anxious':
        return const Color(0xFFFFB347);
      case 'overheated':
        return const Color(0xFFFF5A3C);
      case 'terrified':
        return const Color(0xFFFF2D55);
      default:
        return const Color(0xFF58D6FF);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CreaturePainter(
        time: time,
        emoji: _emoji(),
        aura: _aura(),
        energy: engine.energy,
        warmth: engine.warmth,
        isDead: engine.isDead,
        glitching: engine.glitchTimer > 0,
        touchGlow: touchGlow,
        touchFlinch: touchFlinch,
        touchPos: touchPos,
      ),
    );
  }
}

class _CreaturePainter extends CustomPainter {
  final double time;
  final String emoji;
  final Color aura;
  final double energy;
  final double warmth;
  final bool isDead;
  final bool glitching;
  final double touchGlow;
  final double touchFlinch;
  final Offset? touchPos;

  _CreaturePainter({
    required this.time,
    required this.emoji,
    required this.aura,
    required this.energy,
    required this.warmth,
    required this.isDead,
    required this.glitching,
    required this.touchGlow,
    required this.touchFlinch,
    required this.touchPos,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    final activity = isDead
        ? 0.0
        : (0.55 + energy * 0.65).clamp(0.0, 1.3).toDouble();

    final bob = isDead ? 0.0 : sin(time * 1.4) * 7.0 * (0.4 + energy * 0.6);

    final rot = sin(time * 1.6) * 0.10 * activity;
    final shearX = sin(time * 2.2 + 0.7) * 0.16 * activity +
        (glitching ? sin(time * 14.0) * 0.07 : 0.0);
    final shearY = cos(time * 1.9) * 0.10 * activity;

    final squash = sin(time * 2.6) * 0.06 * activity;
    final scaleX = (1.0 + squash) * (1.0 + touchGlow * 0.08);
    final scaleY = (1.0 - squash * 0.8) * (1.0 + touchGlow * 0.05);

    final leanX = (touchPos != null && warmth > 0.55 && touchFlinch <= 0)
        ? (touchPos!.dx - 0.5) * 10.0
        : 0.0;
    final flinchX =
        touchFlinch > 0 ? sin(time * 44.0) * touchFlinch * 6.0 : 0.0;
    final jitter = glitching ? sin(time * 33.0) * 3.0 : 0.0;

    final auraPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          aura.withOpacity(isDead ? 0.08 : 0.28),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(cx, cy),
          radius: size.shortestSide * 0.62,
        ),
      );
    canvas.drawCircle(
      Offset(cx, cy),
      size.shortestSide * 0.62,
      auraPaint,
    );

    final fontSize = size.shortestSide * 0.78;
    final tp = TextPainter(
      text: TextSpan(
        text: emoji,
        style: TextStyle(fontSize: fontSize, height: 1.0),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final opacity = isDead
        ? 0.35
        : (0.70 + energy * 0.30).clamp(0.55, 1.0).toDouble();

    final drawCenter = Offset(cx + leanX + flinchX + jitter, cy + bob);
    final layerBounds = Rect.fromLTWH(
      -40,
      -40,
      size.width + 80,
      size.height + 80,
    );

    canvas.saveLayer(
      layerBounds,
      Paint()..color = Colors.white.withOpacity(opacity),
    );

    canvas.save();
    canvas.translate(drawCenter.dx, drawCenter.dy);
    canvas.rotate(rot);
    canvas.skew(shearX, shearY);
    canvas.scale(scaleX, scaleY);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CreaturePainter oldDelegate) => true;
}