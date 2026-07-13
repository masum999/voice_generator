/// Abstraction over an on-device LLM. Implementations must run fully offline.
abstract class LlmEngine {
  /// Human-readable engine name for the UI.
  String get name;

  bool get isLoaded;

  /// Load a model from a local file (e.g. a GGUF).
  Future<void> load(String modelPath);

  /// Generate text, streaming tokens as they are produced.
  Stream<String> generate(String prompt, {int maxTokens = 1024});

  /// Abort an in-flight generation.
  void cancel();

  Future<void> dispose();
}
