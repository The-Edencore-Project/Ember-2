import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'ai_manager.dart';

class AISettingsButton extends StatelessWidget {
  const AISettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AIManager>(
      builder: (ctx, ai, _) {
        return IconButton(
          icon: Icon(
            ai.isEnabled ? Icons.auto_fix_high : Icons.auto_fix_high_outlined,
            size: 18,
            color: ai.isEnabled
                ? const Color(0xFFFFD060)
                : const Color(0xFF504858),
          ),
          onPressed: () => _showSettings(context, ai),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          tooltip: ai.isEnabled ? "Her voice is on" : "Give her a voice",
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
      isScrollControlled: true,
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Her voice",
                style: TextStyle(fontSize: 18, color: Colors.white70),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                "Optional. With a key, she says what she feels in her own words. "
                "Without one, she still murmurs — just from what she already knows.",
                style: TextStyle(fontSize: 13, color: Colors.white54),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                obscureText: true,
                decoration: InputDecoration(
                  hintText: "Together.ai key (tvk_...)",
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
                  if (ai.isEnabled)
                    Expanded(
                      child: TextButton(
                        onPressed: () {
                          ai.disable();
                          Navigator.pop(sheetCtx);
                        },
                        child: const Text("Disable",
                            style: TextStyle(color: Colors.white30)),
                      ),
                    ),
                  if (ai.isEnabled) const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF9040),
                      ),
                      onPressed: () {
                        final key = ctrl.text.trim();
                        if (key.isNotEmpty && key != "••••••••") {
                          ai.setApiKey(key);
                        }
                        Navigator.pop(sheetCtx);
                      },
                      child: const Text("Save",
                          style: TextStyle(color: Colors.black87)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}