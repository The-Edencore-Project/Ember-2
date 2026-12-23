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
        glitching: engine