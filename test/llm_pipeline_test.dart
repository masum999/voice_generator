import 'package:flutter_test/flutter_test.dart';
import 'package:voice_generator/models/script_request.dart';
import 'package:voice_generator/services/llm/mock_llm_engine.dart';
import 'package:voice_generator/services/llm/prompt_builder.dart';
import 'package:voice_generator/services/script/script_parser.dart';

void main() {
  test('prompt includes all request parameters', () {
    const builder = PromptBuilder();
    final prompt = builder.buildScriptPrompt(const ScriptRequest(
      topic: 'Benefits of Drinking Water',
      lengthMinutes: 2,
      speakerCount: 4,
      language: 'English',
      tone: 'Friendly',
    ));
    expect(prompt, contains('Benefits of Drinking Water'));
    expect(prompt, contains('4 people'));
    expect(prompt, contains('Speaker D'));
    expect(prompt, contains('Friendly'));
  });

  test('mock LLM output parses into requested number of speakers', () async {
    const builder = PromptBuilder();
    final engine = MockLlmEngine();
    final prompt = builder.buildScriptPrompt(const ScriptRequest(
        topic: 'Healthy sleep', speakerCount: 3));
    final output = (await engine.generate(prompt).toList()).join();
    final script = const ScriptParser().parse(output);

    expect(script.speakers, hasLength(3));
    expect(script.lines.length, greaterThanOrEqualTo(4));
    expect(script.lines.every((l) => l.text.isNotEmpty), isTrue);
  });

  test('cancel stops streaming', () async {
    final engine = MockLlmEngine();
    final tokens = <String>[];
    await for (final t in engine.generate('Topic: x\n2 people')) {
      tokens.add(t);
      if (tokens.length == 3) engine.cancel();
    }
    expect(tokens.length, lessThan(10));
  });
}
