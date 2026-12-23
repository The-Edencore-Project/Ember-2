import 'package:flutter/material.dart';

class SpeechBubble extends StatelessWidget {
  final String text;
  const SpeechBubble({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 190),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xE60B2230),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x88A8ECFF), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x3300C8FF),
            blurRadius: 14,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Color(0xFFE6F8FF),
          fontSize: 13,
          height: 1.35,
          fontFamily: 'monospace',
        ),
      ),
    );
  }
}

class Meter extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  const Meter({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox(
          width: 84,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF7FB6CC),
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
              color: const Color(0xFF0C1E2A),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: const Color(0x332A6A84), width: 1),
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
            color: const Color(0x330B2230),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFF24506A)),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFFB9E6F5),
              fontSize: 13,
              letterSpacing: 1.0,
              fontFamily: 'monospace',
            ),
          ),
        ),
      );
}