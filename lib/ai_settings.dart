import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'ai_manager.dart';

class AISettingsButton extends StatelessWidget {
  const AISettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AIManager>(
      builder: (ctx, ai, _) {
        return TextButton.icon(
          onPressed: () => _showSettings(context, ai),
          icon: Icon(
            ai.isEnabled ? Icons.auto_fix_high : Icons.auto_fix_high_outlined,
            size: 16,
            color: ai.isEnabled ? const Color(0xFFFFD060) : Colors.white54,
          ),
          label: Text(
            ai.isEnabled ? "Voice: ON" : "Give her a voice",
            style: TextStyle(
              color: ai.isEnabled ? const Color(0xFFFFD060) : Colors.white54,
              fontSize: 12,
            ),
          ),
          style: TextButton.styleFrom(minimumSize: const Size(0, 36)),
        );
      },
    );
  }

  void _showSettings(BuildContext ctx, AIManager ai) {
    final ctrl = TextEditingController(text: ai.isEnabled ? "••••••••" : "");
    showModalBottomSheet(
      context: ctx,
      backgroundColor: const Color(0xFF1A1020),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Ember's Voice",
              style: TextStyle(fontSize: 18, color: Colors.white70),
            ),
            const SizedBox(height: 12),
            const Text(
              "Enter your Together.ai API key. Free tier available.",
              style: TextStyle(fontSize: 13, color: Colors.white54),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              obscureText: true,
              decoration: InputDecoration(
                hintText: "tvk_...",
                hintStyle: const TextStyle(color: Colors.white24),
                filled: true,
                fillColor: const Color(0xFF2A1F35),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () {
                      ai.disable();
                      Navigator.pop(sheetCtx);
                    },
                    child: const Text("Disable", style: TextStyle(color: Colors.white30)),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF9040),
                  ),
                  onPressed: () {
                    final key = ctrl.text.trim();
                    if (key.isNotEmpty && key != "••••••••") ai.setApiKey(key);
                    Navigator.pop(sheetCtx);
                  },
                  child: const Text("Save", style: TextStyle(color: Colors.black87)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
