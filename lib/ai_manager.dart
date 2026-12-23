import 'dart:convert';
import 'dart:math';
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
  final Random _rng = Random();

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
      const system = "You are Ember. A small quiet sea creature in a dark reef. "
          "You do not chat. You do not help. You murmur, like bubbles rising. "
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
        return 'you have been alone in the reef for a while, murmuring to yourself.';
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

  String _pick(List<String> list) => list[_rng.nextInt(list.length)];

  String fallbackFor(EmberState s, String trigger) {
    switch (trigger) {
      case 'return':
        return _returnLine(s);
      case 'bored':
        return _boredLine(s);
      case 'touch':
        return _touchLine(s);
      case 'feed':
        return _feedLine(s);
      case 'warm':
        return _warmLine(s);
      case 'cool':
        return _coolLine(s);
      case 'soothe':
        return _sootheLine(s);
      case 'starving':
        return _starvingLine(s);
      case 'death':
        return _pick(['gone.', 'the water stills.', 'goodbye.']);
      case 'rekindle':
        return _pick(['a spark.', 'again.', 'hello again.']);
      default:
        return _pick(['...', 'mm.', 'here.']);
    }
  }

  String _returnLine(EmberState s) {
    if (s.isDead) return _pick(['the light is gone.', 'still water.']);
    if (s.visits <= 1) return _pick(["she's here.", 'hello...', 'new water.']);
    if (s.grudge > 0.55 && s.cause == 'neglect') {
      return _pick(['you left me alone.', 'you were gone.', 'I waited.', 'where were you?']);
    }
    if (s.grudge > 0.55 && s.cause == 'overstimulation') {
      return _pick(['you hurt me last time.', 'too fast, before.', 'I flinched.']);
    }
    if (s.timeInDark > 259200) {
      return _pick(["it's been so long.", 'three days...', 'I counted.']);
    }
    if (s.timeInDark > 86400) {
      return _pick(['a whole day.', 'the tide changed without you.', 'a day is long here.']);
    }
    if (s.userRhythm == 'frantic') {
      return _pick(['you were frantic last time.', 'slow down.', 'breathe with me.']);
    }
    if (s.visits >= 10) {
      return _pick(['you always come back.', 'ten times.', 'I know your shadow.']);
    }
    if (s.visits >= 5) {
      return _pick(['back again.', 'you came back.', 'again...']);
    }
    return _pick(["she's here.", 'oh.', 'you.']);
  }

  String _boredLine(EmberState s) {
    if (s.energy < 0.15) return _pick(['fading...', 'so dim...', 'hungry...']);
    if (s.mood == 'sad') return _pick(['...', 'oh', 'hmm', 'the reef is quiet.']);
    if (s.mood == 'sleepy') return _pick(['mmh...', '...tired...', 'sleepy water.', '...']);
    if (s.mood == 'playful') return _pick(['flicker.', 'bubbles!', 'again.', 'hihi']);
    if (s.mood == 'anxious') {
      return _pick(['too much...', 'slow...', 'stop', 'the current is loud.']);
    }
    if (s.mood == 'overheated') return _pick(['too hot.', 'burning.', 'ahh']);
    if (s.mood == 'terrified') {
      return _pick(['no.', 'please.', 'afraid.', 'the dark moved.']);
    }
    if (s.boredom > 0.55) {
      return _pick([
        'still here.',
        'the light...',
        'waiting...',
        'quiet.',
        'I saw a shadow.',
        'bubbles...',
      ]);
    }
    return _pick(['mm.', '...', 'here.', 'the water moves.']);
  }

  String _touchLine(EmberState s) {
    if (s.grudge > 0.55) return _pick(["don't.", 'no.', 'stop.', 'careful.']);
    if (s.energy < 0.15) return _pick(['...', 'cold...', 'dim.']);
    if (s.mood == 'playful') return _pick(['again.', 'oh!', 'yes.', 'flicker.']);
    if (s.mood == 'sad') return _pick(['...', 'oh.', 'you touched me.']);
    if (s.mood == 'sleepy') return _pick(['mm.', '...', 'warm.']);
    return _pick(['...', 'oh.', 'you.', 'hello.']);
  }

  String _feedLine(EmberState s) {
    if (s.energy >= 0.95) return _pick(['full.', "I can't.", 'no more.']);
    if (s.grudge > 0.55) return _pick(['...', 'fine.', 'I ate.']);
    return _pick(['flares.', 'crumbs.', 'oh.', 'good.']);
  }

  String _warmLine(EmberState s) {
    if (s.grudge > 0.55) return _pick(["don't.", 'no.', 'too close.']);
    if (s.userRhythm == 'frantic') return _pick(['too fast.', 'slow.', 'breathe.']);
    if (s.mood == 'terrified') return _pick(['clings.', 'stay.', 'warm...']);
    return _pick(['warmer.', 'sun.', 'mmm.', 'glow.']);
  }

  String _coolLine(EmberState s) {
    if (s.userRhythm == 'frantic') return _pick(['breathe.', 'slow.', 'there.']);
    if (s.mood == 'overheated') return _pick(['ahh.', 'cooler.', 'steam.']);
    return _pick(['exhales.', 'cooler.', 'ah.', 'the current.']);
  }

  String _sootheLine(EmberState s) {
    if (s.grudge > 0.5) return _pick(['okay.', '...', 'fine.']);
    if (s.mood == 'anxious' || s.mood == 'terrified') {
      return _pick(['calmer.', 'quiet.', 'safe.', 'still.']);
    }
    return _pick(['calmer.', 'quiet.', 'there.', 'settled.']);
  }

  String _starvingLine(EmberState s) {
    if (s.energy < 0.06) return _pick(['fading.', 'so dim...', 'gone soon.']);
    if (s.energy < 0.1) return _pick(['hungry.', 'dim.', 'feed me.']);
    return _pick(['dim.', 'cold.', 'empty.']);
  }
}