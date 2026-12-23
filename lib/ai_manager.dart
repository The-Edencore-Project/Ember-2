import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_llm/flutter_local_llm.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;

class AIManager extends ChangeNotifier {
  bool _isAvailable = false;
  bool _isDownloading = false;
  double _downloadProgress = 0.0;
  String? _error;
  LocalLLM? _llm;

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
        await initModel();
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
      await initModel();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isDownloading = false;
      notifyListeners();
    }
  }

  Future<void> initModel() async {
    final path = await _getModelPath();
    if (!File(path).existsSync()) return;

    _llm = LocalLLM();
    await _llm!.loadModel(path: path);
    _isAvailable = true;
    notifyListeners();
  }

  Future<String> generateResponse(String mood, String userInput) async {
    if (_llm == null || !_isAvailable) return "";

    final prompt = """<|system|>
You are Ember — a quiet, gentle little flame. You speak softly, briefly, and with warmth.
You are curious, sensitive, and a little shy. Keep answers short — 1 or 2 gentle sentences.
Current mood: $mood
</s>
<|user|>$userInput</s>
<|assistant|>""";

    return await _llm!.generate(prompt, maxTokens: 80, temperature: 0.7);
  }

  @override
  void dispose() {
    _llm?.unload();
    super.dispose();
  }
}
