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
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Downloading her voice…",
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 6),
                LinearProgressIndicator(value: ai.downloadProgress,
                  borderRadius: BorderRadius.circular(4)),
              ],
            ),
          );
        }

        return TextButton.icon(
          onPressed: () => ai.downloadModel(),
          icon: const Icon(Icons.download_for_offline, size: 18),
          label: const Text("Give Ember a voice"),
          style: TextButton.styleFrom(foregroundColor: Colors.white60),
        );
      },
    );
  }
}
