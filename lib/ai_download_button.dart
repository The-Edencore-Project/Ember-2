import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'ai_manager.dart';

class AIDownloadButton extends StatelessWidget {
  const AIDownloadButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AIManager>(
      builder: (ctx, ai, _) {
        if (ai.isAvailable) return const SizedBox.shrink();

        if (ai.isDownloading) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Voice pack (offline LLM)",
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(value: ai.downloadProgress > 0 ? ai.downloadProgress : null),
                if (ai.error != null) ...[
                  const SizedBox(height: 4),
                  Text(ai.error!, style: const TextStyle(color: Colors.redAccent, fontSize: 10)),
                ],
              ],
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: TextButton.icon(
            onPressed: ai.downloadModel,
            icon: const Icon(Icons.download_for_offline_outlined, size: 16),
            label: const Text("Give her a voice", style: TextStyle(fontSize: 12)),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white54,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            ),
          ),
        );
      },
    );
  }
}
