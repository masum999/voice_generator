import 'dart:async';

import 'package:llama_cpp_dart/llama_cpp_dart.dart';

import 'llm_engine.dart';

/// LLM engine backed by llama.cpp (GGUF models) via `llama_cpp_dart` FFI.
///
/// Runs on CPU with quantized models (Q4_K_M recommended). The native
/// library is bundled per platform (`libllama.so` on Android; on iOS the
/// static lib is linked into the runner and resolved from the process).
class LlamaLlmEngine implements LlmEngine {
  Llama? _llama;
  bool _cancelRequested = false;

  @override
  String get name => 'llama.cpp';

  @override
  bool get isLoaded => _llama != null;

  @override
  Future<void> load(String modelPath) async {
    await dispose();
    final contextParams = ContextParams()
      ..nCtx = 2048
      ..nBatch = 512;
    final samplerParams = SamplerParams()
      ..temp = 0.7
      ..topK = 40
      ..topP = 0.9;
    _llama = Llama(
      modelPath,
      modelParams: ModelParams(),
      contextParams: contextParams,
      samplerParams: samplerParams,
    );
  }

  @override
  Stream<String> generate(String prompt, {int maxTokens = 1024}) async* {
    final llama = _llama;
    if (llama == null) {
      throw StateError('No LLM model loaded');
    }
    _cancelRequested = false;
    llama.setPrompt(prompt);
    var emitted = 0;
    await for (final piece in llama.generateText()) {
      if (_cancelRequested) break;
      yield piece;
      if (++emitted >= maxTokens) break;
    }
    llama.clear();
  }

  @override
  void cancel() => _cancelRequested = true;

  @override
  Future<void> dispose() async {
    _llama?.dispose();
    _llama = null;
  }
}
