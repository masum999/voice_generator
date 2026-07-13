/// App-wide constants.
class AppConstants {
  AppConstants._();

  static const appName = 'Voice Generator';

  /// Directory names under the app documents directory.
  static const modelsDir = 'models';
  static const llmModelsDir = 'models/llm';
  static const ttsModelsDir = 'models/tts';
  static const audioDir = 'audio';
  static const segmentsDir = 'audio/segments';

  /// Hive boxes.
  static const historyBox = 'history';
  static const settingsBox = 'settings';
  static const voiceProfilesBox = 'voice_profiles';

  /// Default silence inserted between dialogue lines (ms).
  static const defaultGapMs = 350;

  /// Default fade applied at segment boundaries (ms).
  static const defaultFadeMs = 15;

  /// Target sample rate of the final stitched audio.
  static const outputSampleRate = 22050;
}
