import 'dart:io';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../../models/voice_profile.dart';
import '../audio/wav_codec.dart';
import 'tts_engine.dart';

/// Neural TTS via sherpa-onnx running Piper/VITS (or Kokoro) ONNX models.
///
/// Fully offline; multi-speaker models expose hundreds of distinct voices via
/// speaker ids, which the voice profiles map onto.
class PiperTtsEngine implements TtsEngine {
  PiperTtsEngine({required this.modelPath, this.tokensPath, this.dataDir});

  /// Path to the `.onnx` VITS/Piper model.
  final String modelPath;

  /// Path to `tokens.txt` (defaults to `<model>.tokens.txt` or the
  /// `tokens.txt` next to the model).
  final String? tokensPath;

  /// espeak-ng data dir for phonemization, if the model requires it.
  final String? dataDir;

  sherpa.OfflineTts? _tts;

  @override
  String get name => 'Piper (sherpa-onnx)';

  @override
  bool get isReady => _tts != null;

  @override
  Future<void> init() async {
    if (_tts != null) return;
    sherpa.initBindings();

    final modelDir = File(modelPath).parent.path;
    final tokens = tokensPath ??
        [
          '$modelPath.tokens.txt',
          '$modelDir/tokens.txt',
        ].firstWhere((p) => File(p).existsSync(), orElse: () => '');

    final config = sherpa.OfflineTtsConfig(
      model: sherpa.OfflineTtsModelConfig(
        vits: sherpa.OfflineTtsVitsModelConfig(
          model: modelPath,
          tokens: tokens,
          dataDir: dataDir ?? '',
        ),
        numThreads: Platform.numberOfProcessors.clamp(1, 4),
        debug: false,
        provider: 'cpu',
      ),
    );
    _tts = sherpa.OfflineTts(config);
  }

  @override
  Future<PcmAudio> synthesize(String text, VoiceProfile voice) async {
    final tts = _tts;
    if (tts == null) throw StateError('PiperTtsEngine not initialized');

    final prosody = emotionProsody(voice.emotion);
    final audio = tts.generate(
      text: text,
      sid: voice.speakerId,
      speed: (voice.speed * prosody.speed).clamp(0.5, 2.0),
    );

    var pcm = PcmAudio(
      samples: Float32List.fromList(audio.samples),
      sampleRate: audio.sampleRate,
    );

    // VITS has no pitch knob; approximate pitch shift by playback-rate change
    // (resample without adjusting the declared rate), then restore speed loss
    // is negligible for the small factors used by the presets.
    final pitchFactor = (voice.pitch * prosody.pitch).clamp(0.5, 2.0);
    if ((pitchFactor - 1.0).abs() > 0.02) {
      final shifted = pcm.resample((pcm.sampleRate / pitchFactor).round());
      pcm = PcmAudio(samples: shifted.samples, sampleRate: pcm.sampleRate);
    }

    return pcm.withGain(voice.energy * prosody.energy);
  }

  @override
  Future<void> dispose() async {
    _tts?.free();
    _tts = null;
  }
}
