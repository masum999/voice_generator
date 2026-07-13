import 'package:flutter_test/flutter_test.dart';
import 'package:voice_generator/models/dialogue.dart';
import 'package:voice_generator/models/voice_profile.dart';
import 'package:voice_generator/services/script/voice_assigner.dart';

void main() {
  const assigner = VoiceAssigner();

  DialogueScript script(List<String> speakers) => DialogueScript(lines: [
        for (final s in speakers) DialogueLine(speaker: s, text: 'Line by $s'),
      ]);

  test('distinct speakers get distinct voices', () {
    final result = assigner.assign(script(['A', 'B', 'C', 'D']));
    final ids = result.lines.map((l) => l.voice!.id).toSet();
    expect(ids, hasLength(4));
  });

  test('same speaker keeps the same voice across lines', () {
    final result = assigner.assign(script(['A', 'B', 'A', 'B', 'A']));
    final aVoices =
        result.lines.where((l) => l.speaker == 'A').map((l) => l.voice!.id).toSet();
    expect(aVoices, hasLength(1));
  });

  test('manual assignment wins', () {
    final narrator =
        VoiceProfile.presets.firstWhere((v) => v.id == 'narrator');
    final result =
        assigner.assign(script(['A', 'B']), manual: {'A': narrator});
    expect(result.lines.first.voice!.id, 'narrator');
    expect(result.lines[1].voice!.id, isNot('narrator'));
  });

  test('more speakers than voices cycles the pool', () {
    final pool = VoiceProfile.presets.take(2).toList();
    final result = assigner.assign(script(['A', 'B', 'C']), pool: pool);
    expect(result.lines.every((l) => l.voice != null), isTrue);
  });

  test('shuffle with seed is deterministic', () {
    final r1 = assigner.assign(script(['A', 'B']), shuffle: true, seed: 42);
    final r2 = assigner.assign(script(['A', 'B']), shuffle: true, seed: 42);
    expect(r1.lines.first.voice!.id, r2.lines.first.voice!.id);
  });
}
