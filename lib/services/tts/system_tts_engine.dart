import 'dart:io';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../models/voice_profile.dart';
import '../audio/wav_codec.dart';
import 'tts_engine.dart';

/// Fallback TTS using the platform's built-in offline voices
/// (Android TextToSpeech / iOS AVSpeechSynthesizer).
///
/// Works with zero model downloads. Distinct voices are picked from the
/// installed system voices, split by apparent gender where the platform
/// exposes it. On iOS `synthesizeToFile` produces CAF; this engine is
/// therefore preferred on Android — on iOS install a Piper model instead.
class SystemTtsEngine implements TtsEngine {
  final FlutterTts _tts = FlutterTts();
  final WavCodec _codec = const WavCodec();
  List<Map<String, String>> _voices = [];
  bool _ready = false;

  @override
  String get name => 'System TTS';

  @override
  bool get isReady => _ready;

  @override
  Future<void> init() async {
    if (_ready) return;
    await _tts.awaitSynthCompletion(true);
    final raw = await _tts.getVoices;
    _voices = [
      if (raw is List)
        for (final v in raw)
          if (v is Map)
            {
              'name': '${v['name']}',
              'locale': '${v['locale']}',
            },
    ];
    _ready = true;
  }

  /// Picks a concrete system voice for a profile: explicit name first, then
  /// a deterministic spread across available voices by speakerId.
  Map<String, String>? _pickVoice(VoiceProfile profile) {
    if (_voices.isEmpty) return null;
    if (profile.systemVoiceName != null) {
      for (final v in _voices) {
        if (v['name'] == profile.systemVoiceName) return v;
      }
    }
    return _voices[profile.speakerId % _voices.length];
  }

  @override
  Future<PcmAudio> synthesize(String text, VoiceProfile voice) async {
    if (!_ready) await init();

    final prosody = emotionProsody(voice.emotion);
    final system = _pickVoice(voice);
    if (system != null) await _tts.setVoice(system);
    await _tts.setPitch((voice.pitch * prosody.pitch).clamp(0.5, 2.0));
    await _tts.setSpeechRate((0.5 * voice.speed * prosody.speed).clamp(0.1, 1.0));

    final dir = await getTemporaryDirectory();
    final fileName = 'tts_${DateTime.now().microsecondsSinceEpoch}.wav';
    final fullPath = p.join(dir.path, fileName);

    if (Platform.isAndroid) {
      await _tts.synthesizeToFile(text, fullPath, true);
    } else {
      await _tts.synthesizeToFile(text, fileName);
    }

    final file = File(fullPath);
    if (!await file.exists()) {
      throw StateError('System TTS did not produce output at $fullPath');
    }
    final pcm = _codec.decode(await file.readAsBytes());
    await file.delete();
    return pcm.withGain(voice.energy * prosody.energy);
  }

  @override
  Future<void> dispose() async {
    await _tts.stop();
    _ready = false;
  }
}
