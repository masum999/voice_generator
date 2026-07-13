import 'package:flutter_test/flutter_test.dart';
import 'package:voice_generator/services/script/script_parser.dart';

void main() {
  const parser = ScriptParser();

  test('parses canonical Speaker X: format', () {
    final script = parser.parse('''
Speaker A: Hello everyone, welcome to the show.
Speaker B: Thanks! Happy to be here.
Speaker A: Let's get started.
''');
    expect(script.lines, hasLength(3));
    expect(script.speakers, ['A', 'B']);
    expect(script.lines[0].speaker, 'A');
    expect(script.lines[1].text, 'Thanks! Happy to be here.');
  });

  test('handles markdown bold and dash separators', () {
    final script = parser.parse('''
**Speaker A:** First line.
- Speaker B - Second line.
''');
    expect(script.lines, hasLength(2));
    expect(script.lines[0].text, 'First line.');
    expect(script.speakers, ['A', 'B']);
  });

  test('joins multi-line continuations', () {
    final script = parser.parse('''
Speaker A: This line continues
onto the next line.
Speaker B: Short reply.
''');
    expect(script.lines, hasLength(2));
    expect(script.lines[0].text, 'This line continues onto the next line.');
  });

  test('supports named speakers and bare labels', () {
    final script = parser.parse('''
Host: Welcome back.
Guest: Glad to be here.
a: lowercase bare label.
''');
    expect(script.speakers, ['Host', 'Guest', 'A']);
  });

  test('ignores non-dialogue lines', () {
    final script = parser.parse('''
Note: this should be skipped.
Topic: also skipped.

Speaker A: Real dialogue.
''');
    expect(script.lines, hasLength(1));
    expect(script.lines.single.speaker, 'A');
  });

  test('empty input produces empty script', () {
    expect(parser.parse('').isEmpty, isTrue);
  });
}
