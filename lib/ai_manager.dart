import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;

class AIManager extends ChangeNotifier {
  bool _isAvailable = false;
  bool _isDownloading = false;
  double _downloadProgress = 0.0;
  String? _error;

  bool get isAvailable => _isAvailable;
  bool get isDownloading => _isDownloading;
  double get downloadProgress => _downloadProgress;
  String? get error => _error;

  static const String modelUrl =
      "https://huggingface.co/TinyLlama/TinyLlama-1.1B-Chat-v1.0/resolve/main/tinyllama-1.1b-chat-v1.0.Q4_K_M.gguf";
  static const String modelFilename = "tinyllama-1.1b-chat.Q4_K_M.gguf";

  Future<String> _getModelPath() async {
    final dir = await getApplicationDocumentsDirectory();
    return "${dir.path}/$modelFilename";
  }

  Future<bool> checkModelExists() async {
    final path = await _getModelPath();
    return File(path).existsSync();
  }

  Future<void> downloadModel() async {
    _error = null;
    _isDownloading = true;
    _downloadProgress = 0.0;
    notifyListeners();

    try {
      final path = await _getModelPath();
      final file = File(path);

      if (await file.exists()) {
        _isAvailable = true;
        notifyListeners();
        return;
      }

      final req = http.Request('GET', Uri.parse(modelUrl));
      final resp = await req.send();

      if (resp.statusCode != 200) throw Exception("Download failed");

      final total = resp.contentLength ?? 0;
      final bytes = <int>[];

      await for (final chunk in resp.stream) {
        bytes.addAll(chunk);
        if (total > 0) {
          _downloadProgress = bytes.length / total;
          notifyListeners();
        }
      }

      await file.writeAsBytes(bytes);
      _isAvailable = true;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isDownloading = false;
      notifyListeners();
    }
  }

  Future<String> generateFallbackResponse(String mood, String userInput) async {
    // Scripted responses — ALWAYS works, no AI needed
    await Future.delayed(const Duration(milliseconds: 600));
    
    final responses = {
      "happy": [
        "I like being here with you. 💛",
        "You feel warm today.",
        "Everything feels gentle right now."
      ],
      "neutral": [
        "I'm here. ✨",
        "You're thinking, I can tell.",
        "It's quiet, isn't it?"
      ],
      "sad": [
        "It's okay to feel this way. 💜",
        "I'll sit with you a while.",
        "Rest now. I'm not going anywhere."
      ],
      "sleepy": [
        "Getting soft... zzz",
        "The world feels slow today.",
        "Close your eyes. I'll keep watch."
      ],
      "playful": [
        "You're fun! ✨",
        "Flicker flicker! 🔥",
        "Hehe, you make me glow brighter!"
      ]
    };

    final list = responses[mood] ?? responses["neutral"]!;
    return (list..shuffle()).first;
  }
}
