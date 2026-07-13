import 'dart:async';

import 'llm_engine.dart';

/// Deterministic offline "LLM" used when no GGUF model is installed yet and
/// in tests. Produces a valid multi-speaker script for any topic so the whole
/// pipeline stays usable out of the box.
class MockLlmEngine implements LlmEngine {
  bool _loaded = false;
  bool _cancelRequested = false;

  @override
  String get name => 'Built-in template writer';

  @override
  bool get isLoaded => _loaded;

  @override
  Future<void> load(String modelPath) async {
    _loaded = true;
  }

  @override
  Stream<String> generate(String prompt, {int maxTokens = 1024}) async* {
    _loaded = true;
    _cancelRequested = false;

    final topic = _extract(prompt, 'Topic:') ?? 'this topic';
    final speakerCount =
        int.tryParse(RegExp(r'(\d+)\s+people').firstMatch(prompt)?.group(1) ?? '') ?? 2;
    final labels = List.generate(speakerCount, (i) => String.fromCharCode(65 + i));

    final lines = <String>[
      'Speaker ${labels[0]}: Welcome everyone! Today we are talking about $topic.',
      if (speakerCount > 1)
        'Speaker ${labels[1]}: Thanks for having me. This is a subject I really care about.',
      'Speaker ${labels[0]}: Let us start with the basics. Why does $topic matter so much?',
      for (var i = 1; i < speakerCount; i++)
        'Speaker ${labels[i]}: In my experience, the most important thing about $topic is understanding how it affects our daily lives.',
      'Speaker ${labels[0]}: That is a great point. Can you give a practical example?',
      if (speakerCount > 1)
        'Speaker ${labels[1]}: Of course. Even small changes make a real difference over time.',
      for (var i = 2; i < speakerCount; i++)
        'Speaker ${labels[i]}: I completely agree, and I would add that consistency matters more than intensity.',
      'Speaker ${labels[0]}: Wonderful insights from everyone. Thanks for joining, and see you next time!',
    ];

    // Stream word by word to exercise the streaming path in the UI.
    for (final line in lines) {
      for (final word in line.split(' ')) {
        if (_cancelRequested) return;
        yield '$word ';
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      yield '\n';
    }
  }

  String? _extract(String prompt, String key) {
    for (final line in prompt.split('\n')) {
      if (line.startsWith(key)) return line.substring(key.length).trim();
    }
    return null;
  }

  @override
  void cancel() => _cancelRequested = true;

  @override
  Future<void> dispose() async {
    _loaded = false;
  }
}
