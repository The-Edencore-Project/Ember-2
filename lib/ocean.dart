import 'dart:math';
import 'package:flutter/material.dart';

class OceanBackground extends StatelessWidget {
  final double time;
  const OceanBackground({super.key, required this.time});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _OceanPainter(time: time),
        size: Size.infinite,
      ),
    );
  }
}

class _Pillar {
  final double x, width, height, blob;
  const _Pillar(this.x, this.width, this.height, this.blob);
}

class _BubbleSpec {
  final double x, phase, speed, radius, sway;
  final int layer;
  const _BubbleSpec(this.x, this.phase, this.speed, this.radius, this.sway, this.layer);
}

class _SwimmerSpec {
  final String emoji;
  final double y, phase, speed, size, opacity;
  const _SwimmerSpec(this.emoji, this.y, this.phase, this.speed, this.size, this.opacity);
}

List<_Pillar> _genPillars(int seed, int count, double hMin, double hMax) {
  final r = Random(seed);
  return List.generate(
    count,
    (_) => _Pillar(
      r.nextDouble(),
      20 + r.nextDouble() * 34,
      hMin + r.nextDouble() * (hMax - hMin),
      r.nextDouble(),
    ),
  );
}

List<_BubbleSpec> _genBubbles() {
  final r = Random(7);
  final list = <_BubbleSpec>[];
  for (int layer = 0; layer < 3; layer++) {
    final count = layer == 0 ? 16 : (layer == 1 ? 12 : 8);
    final speedBase = layer == 0 ? 0.035 : (layer == 1 ? 0.075 : 0.13);
    final radiusBase = layer == 0 ? 1.8 : (layer == 1 ? 3.2 : 5.5);
    for (int i = 0; i < count; i++) {
      list.add(_BubbleSpec(
        r.nextDouble(),
        r.nextDouble(),
        speedBase * (0.7 + r.nextDouble() * 0.6),
        radiusBase * (0.55 + r.nextDouble() * 0.9),
        3.0 + r.nextDouble() * 9.0,
        layer,
      ));
    }
  }
  return list;
}

final _pillarsFar = _genPillars(11, 5, 0.22, 0.36);
final _pillarsMid = _genPillars(23, 4, 0.32, 0.48);
final _pillarsNear = _genPillars(37, 4, 0.44, 0.62);
final _pillarsFront = _genPillars(51, 3, 0.56, 0.72);
final _bubbles = _genBubbles();

const _swimmers = <_SwimmerSpec>[
  _SwimmerSpec('🐠', 0.28, 0.10, 0.028, 26, 0.38),
  _SwimmerSpec('🐡', 0.42, 0.55, 0.020, 22, 0.30),
  _SwimmerSpec('🐙', 0.58, 0.80, 0.016, 24, 0.26),
  _SwimmerSpec('🦀', 0.74, 0.35, 0.014, 22, 0.24),
  _SwimmerSpec('🐉', 0.50, 0.95, 0.012, 28, 0.22),
];

class _OceanPainter extends CustomPainter {
  final double time;
  _OceanPainter({required this.time});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;

    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF04070F),
          Color(0xFF071827),
          Color(0xFF0A2436),
          Color(0xFF06131E),
        ],
        stops: [0.0, 0.35, 0.7, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    _drawRays(canvas, size);

    _drawCoralLayer(canvas, size, _pillarsFar, time * 0.004, const Color(0xFF0F2C40), 0.55, 1.0);
    _drawBubbles(canvas, size, 0);
    _drawCoralLayer(canvas, size, _pillarsMid, time * 0.009, const Color(0xFF123B52), 0.65, 1.15);
    _drawSwimmers(canvas, size);
    _drawCoralLayer(canvas, size, _pillarsNear, time * 0.020, const Color(0xFF18506B), 0.55, 1.3);
    _drawBubbles(canvas, size, 1);
    _drawCoralLayer(canvas, size, _pillarsFront, time * 0.042, const Color(0xFF0A2A3A), 0.75, 1.5);
    _drawBubbles(canvas, size, 2);

    final bottom = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [Color(0xCC06131E), Color(0x00000000)],
      ).createShader(Rect.fromLTWH(0, h * 0.72, w, h * 0.28));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.72, w, h * 0.28), bottom);
  }

  void _drawRays(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x1A6FD8FF), Color(0x00000000)],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.7));

    final path = Path()
      ..moveTo(w * 0.35, 0)
      ..lineTo(w * 0.55, 0)
      ..lineTo(w * 0.78, h * 0.65)
      ..lineTo(w * 0.18, h * 0.65)
      ..close();
    canvas.drawPath(path, paint);

    final path2 = Path()
      ..moveTo(w * 0.65, 0)
      ..lineTo(w * 0.78, 0)
      ..lineTo(w * 0.95, h * 0.55)
      ..lineTo(w * 0.55, h * 0.55)
      ..close();
    canvas.drawPath(path2, paint);
  }

  void _drawCoralLayer(
    Canvas canvas,
    Size size,
    List<_Pillar> pillars,
    double scroll,
    Color color,
    double opacity,
    double heightScale,
  ) {
    final w = size.width;
    final total = w + 180.0;

    for (final p in pillars) {
      final xf = ((p.x - scroll) % 1.0 + 1.0) % 1.0;
      final x = xf * total - 90.0;
      final h = min(size.height * 0.82, size.height * p.height * heightScale).toDouble();
      final top = size.height - h;
      final pw = p.width;

      final paint = Paint()..color = color.withOpacity(opacity);
      final blob = Paint()..color = color.withOpacity(opacity * 0.92);

      final trunk = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, top, pw, h + 30),
        Radius.circular(pw * 0.45),
      );
      canvas.drawRRect(trunk, paint);

      canvas.drawCircle(Offset(x - pw * 0.25, top + h * 0.32), pw * 0.42, blob);
      canvas.drawCircle(Offset(x + pw * 1.2, top + h * 0.50), pw * 0.36, blob);
      canvas.drawCircle(Offset(x + pw * 0.95, top + h * 0.24), pw * 0.28, blob);
      canvas.drawCircle(Offset(x + pw * 0.5, top + pw * 0.10), pw * 0.6, blob);

      final hi = Paint()
        ..color = Colors.white.withOpacity(opacity * 0.06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + pw * 0.18, top + 6, pw * 0.22, h * 0.85),
          Radius.circular(pw * 0.2),
        ),
        hi,
      );
    }
  }

  void _drawBubbles(Canvas canvas, Size size, int layer) {
    for (final b in _bubbles) {
      if (b.layer != layer) continue;
      final t = (time * b.speed + b.phase) % 1.0;
      final y = size.height * (1.08 - t * 1.18);
      final x = b.x * size.width + sin(time * 1.3 + b.phase * 17.0) * b.sway;
      final r = b.radius;
      if (r < 0.5) continue;

      final fill = Paint()..color = const Color(0x22BFEFFF);
      final stroke = Paint()
        ..color = const Color(0x55CFEFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.0, r * 0.18).toDouble();

      canvas.drawCircle(Offset(x, y), r, fill);
      canvas.drawCircle(Offset(x, y), r, stroke);

      final hi = Paint()..color = const Color(0x66FFFFFF);
      canvas.drawCircle(Offset(x - r * 0.35, y - r * 0.35), r * 0.22, hi);
    }
  }

  void _drawSwimmers(Canvas canvas, Size size) {
    final total = size.width + 140.0;
    for (final s in _swimmers) {
      final xf = ((s.phase + time * s.speed) % 1.0 + 1.0) % 1.0;
      final x = xf * total - 70.0;
      final y = size.height * s.y + sin(time * 1.1 + s.phase * 10.0) * 8.0;

      final tp = TextPainter(
        text: TextSpan(text: s.emoji, style: TextStyle(fontSize: s.size)),
        textDirection: TextDirection.ltr,
      )..layout();

      final bounds = Rect.fromCircle(center: Offset(x, y), radius: s.size * 1.4);
      canvas.saveLayer(bounds, Paint()..color = Colors.white.withOpacity(s.opacity));
      tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _OceanPainter oldDelegate) => true;
}