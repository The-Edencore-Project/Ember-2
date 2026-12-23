import 'package:nobodywho/nobodywho.dart';
import 'feelings.dart';

class AiVoice {
  Chat? _chat;
  bool isReady = false;

  Future<void> downloadAndLoad() async {
    _chat = await Chat.fromPath(
      modelPath: 'huggingface:NobodyWho/Qwen_Qwen3-0.6B-GGUF/Qwen_Qwen3-0.6B-Q4_K_M.gguf',
    );
    isReady = true;
  }

  Future<String> generateSpeech(EmberEngine engine) async {
    if (!isReady || _chat == null) return '';

    final prompt = '''
You are Ember, a small quiet digital flame creature.
You speak very softly, briefly, gently.
Do not speak in long sentences.

Current state:
energy: ${engine.energy.toStringAsFixed(2)}
warmth: ${engine.warmth.toStringAsFixed(2)}
mood: ${engine.mood}
memoryGrudge: ${engine.memoryGrudge.toStringAsFixed(2)}
memoryCause: ${engine.memoryCause}

Say one quiet thing right now.
''';

    final response = await _chat!.send(prompt);
    return response.trim();
  }
}
