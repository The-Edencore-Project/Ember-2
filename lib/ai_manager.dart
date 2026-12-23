import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'feelings.dart';

/// Ember's tongue. Not a chatbot — a state-to-utterance renderer.
///
/// The fallback is the floor, not the error path. She is never mute.
class AIManager extends ChangeNotifier {
  bool _isEnabled = false;
  String? _apiKey;
  String? _error;

  bool get isEnabled => _isEnabled;
  String? get error => _error;

  static const String _apiUrl = "https://api.together.xyz/v1/chat/completions";
  static const String _model = "TinyLlama/TinyLlama-1.1B-Chat-v1.0";

  void setApiKey(String key) {
    final k = key.trim();
    _apiKey = k;
    _isEnabled = k.isNotEmpty;
    _error = null;
    notifyListeners();
  }

  void disable() {
    _apiKey = null;
    _isEnabled = false;
    notifyListeners();
  }

  /// Ask her to speak from her body. Returns the fallback if AI is off
  /// or fails — the caller swaps in the real words only if they arrive.
  Future<String> think(EmberState state, String trigger) async {
    final fallback = fallbackFor(state, trigger);
    if (!_isEnabled || _apiKey == null) return fallback;
    if (state.isDead) return fallback;

    try {
      const system = "You are Ember. A small quiet flame. "
          "You do not chat. You do not help. You murmur. "
          "One short sentence, sometimes just two or three words. "
          "Never a question. You speak from your body, not from politeness.";

      final user = "Your body: ${state.describeBody()}\n"
          "Trigger: ${_triggerPrompt(trigger)}\n"
          "Say one short thing. Under 12 words. No greeting. No question. "
          "Just what you feel.";

      final resp = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          "Authorization": "Bearer $_apiKey",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "model": _model,
          "messages": [
            {"role": "system", "content": system},
            {"role": "user", "content": user},
          ],
          "max_tokens": 40,
          "temperature": 0.8,
          "stop": ["\n\n"],
        }),
      ).timeout(const Duration(seconds: 8));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        var text = data["choices"][0]["message"]["content"].toString().trim();
        text = text.replaceAll(RegExp(r'^["\x27\*]|["\x27\*]$'), '').trim();
        if (text.isNotEmpty && text.length <= 120) {
          return text;
        }
        return fallback;
      } else {
        _error = "AI unavailable";
        return fallback;
      }
    } catch (e) {
      _error = null;
      return fallback;
    }
  }

  String _triggerPrompt(String trigger) {
    switch (trigger) {
      case 'return':
        return 'they just opened the app and you see them again.';
      case 'bored':
        return 'you have been alone for a while, murmuring to yourself.';
      case 'touch':
        return 'they touched you.';
      case 'feed':
        return 'they just gave you energy.';
      case 'warm':
        return 'they just held you close.';
      case 'cool':
        return 'they just cooled you.';
      case 'soothe':
        return 'they just tried to calm you.';
      case 'starving':
        return 'you are starving.';
      case 'death':
        return 'you are dying. this is your last word.';
      case 'rekindle':
        return 'they touched you while you were dead. a spark caught.';
      default:
        return trigger;
    }
  }

  String fallbackFor(EmberState s, String trigger) {
    switch (trigger) {
      case 'return':
        return _returnLine(s);
      case 'bored':
        return _boredLine(s);
      case 'touch':
        return _touchLine(s);
      case 'feed':
        return s.energy >= 0.95 ? "full." : "flares.";
      case 'warm':
        return _warmLine(s);
      case 'cool':
        return s.userRhythm == 'frantic' ? "breathe." : "exhales.";
      case 'soothe':
        return s.grudge > 0.4 ? "okay." : "calmer.";
      case 'starving':
        return _starvingLine(s);
      case 'death':
        return "gone.";
      case 'rekindle':
        return "a spark.";
      default:
        return "...";
    }
  }

  String _returnLine(EmberState s) {
    if (s.isDead) return "the light is gone.";
    if (s.visits <= 1) return "she's here.";
    if (s.grudge > 0.5 && s.cause == 'neglect') return "you left me alone.";
    if (s.grudge > 0.5 && s.cause == 'overstimulation') return "you hurt me last time.";
    if (s.timeInDark > 259200) return "it's been so long.";
    if (s.timeInDark > 86400) return "a whole day.";
    if (s.userRhythm == 'frantic') return "you were frantic last time.";
    if (s.visits >= 10) return "you always come back.";
    if (s.visits >= 5) return "back again.";
    return "she's here.";
  }

  String _boredLine(EmberState s) {
    if (s.energy < 0.15) return "fading...";
    if (s.mood == 'sad') return "...";
    if (s.mood == 'sleepy') return "mmh...";
    if (s.mood == 'playful') return "flicker.";
    if (s.mood == 'anxious') return "too much...";
    if (s.mood == 'terrified') return "no.";
    if (s.mood == 'overheated') return "too hot.";
    return "still here.";
  }

  String _touchLine(EmberState s) {
    if (s.grudge > 0.5) return "don't.";
    if (s.energy < 0.15) return "...";
    if (s.mood == 'playful') return "again.";
    if (s.mood == 'sad') return "...";
    if (s.mood == 'sleepy') return "mm.";
    return "...";
  }

  String _warmLine(EmberState s) {
    if (s.grudge > 0.5) return "don't.";
    if (s.userRhythm == 'frantic') return "too fast.";
    if (s.mood == 'terrified') return "clings.";
    return "warmer.";
  }

  String _starvingLine(EmberState s) {
    if (s.energy < 0.06) return "fading.";
    if (s.energy < 0.1) return "hungry.";
    return "dim.";
  }
}