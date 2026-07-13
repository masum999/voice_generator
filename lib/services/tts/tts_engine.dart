import '../../models/voice_profile.dart';
import '../audio/wav_codec.dart';

/// Abstraction over an offline text-to-speech engine.
abstract class TtsEngine {
  String get name;

  bool get isReady;

  /// Prepare the engine (load ONNX model, query system voices, ...).
  Future<void> init();

  /// Synthesize [text] with [voice] and return raw PCM audio.
  Future<PcmAudio> synthesize(String text, VoiceProfile voice);

  Future<void> dispose();
}

/// Maps an [Emotion] to prosody adjustments for engines without native
/// style control: (speedFactor, pitchFactor, energyFactor).
({double speed, double pitch, double energy}) emotionProsody(Emotion emotion) {
  switch (emotion) {
    case Emotion.happy:
      return (speed: 1.08, pitch: 1.08, energy: 1.1);
    case Emotion.angry:
      return (speed: 1.1, pitch: 0.95, energy: 1.3);
    case Emotion.excited:
      return (speed: 1.15, pitch: 1.12, energy: 1.25);
    case Emotion.calm:
      return (speed: 0.92, pitch: 0.98, energy: 0.9);
    case Emotion.serious:
      return (speed: 0.95, pitch: 0.95, energy: 1.0);
    case Emotion.sad:
      return (speed: 0.85, pitch: 0.9, energy: 0.8);
    case Emotion.motivational:
      return (speed: 1.05, pitch: 1.05, energy: 1.2);
    case Emotion.storytelling:
      return (speed: 0.93, pitch: 1.0, energy: 1.05);
    case Emotion.neutral:
      return (speed: 1.0, pitch: 1.0, energy: 1.0);
  }
}
