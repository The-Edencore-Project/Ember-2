import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class AIManager extends ChangeNotifier {
  bool _isEnabled = false;
  String? _apiKey;
  String? _error;

  bool get isEnabled => _isEnabled;
  String? get error => _error;

  static const String _apiUrl = "https://api.together.xyz/v1/chat/completions";
  static const String _model = "TinyLlama/TinyLlama-1.1B-Chat-v1.0";

  void setApiKey(String key) {
    _apiKey = key.trim();
    _isEnabled = _apiKey.isNotEmpty;
    _error = null;
    notifyListeners();
  }

  void disable() {
    _apiKey = null;
    _isEnabled = false;
    notifyListeners();
  }

  Future<String> generateResponse(String mood, String userInput) async {
    if (!_isEnabled || _apiKey == null) return _fallback(mood);

    try {
      final prompt = """<|system|>
You are Ember — a quiet, gentle little flame. You speak softly, briefly, and with warmth.
You are curious, sensitive, and a little shy. Keep answers short — 1 or 2 gentle sentences.
Current mood: $mood
</s>
<|user|>$userInput</s>
<|assistant|>""";

      final resp = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          "Authorization": "Bearer $_apiKey",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "model": _model,
          "messages": [
            {"role": "user", "content": prompt}
          ],
          "max_tokens": 128,
          "temperature": 0.7,
          "stop": ["</s>"],
        }),
      ).timeout(const Duration(seconds: 15));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final text = data["choices"][0]["message"]["content"].toString().trim();
        return text.isNotEmpty ? text : _fallback(mood);
      } else {
        _error = "AI unavailable";
        return _fallback(mood);
      }
    } catch (e) {
      _error = null;
      return _fallback(mood);
    }
  }

  String _fallback(String mood) {
    final responses = {
      "happy": ["I like being here with you. 💛", "You feel warm today."],
      "neutral": ["I'm here. ✨", "It's quiet, isn't it?"],
      "sad": ["I'll sit with you a while.", "Rest now. I'm not going anywhere."],
      "sleepy": ["Getting soft... zzz", "Close your eyes. I'll keep watch."],
      "playful": ["Flicker flicker! 🔥", "You make me glow brighter!"]
    };
    final list = responses[mood] ?? responses["neutral"]!;
    return (list..shuffle()).first;
  }
}
