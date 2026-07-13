import 'dart:math';

import '../../models/dialogue.dart';
import '../../models/voice_profile.dart';

/// Assigns a [VoiceProfile] to every dialogue line.
///
/// Manual assignments (speaker label → profile) take precedence; remaining
/// speakers get distinct voices from the pool, cycling if there are more
/// speakers than voices.
class VoiceAssigner {
  const VoiceAssigner();

  DialogueScript assign(
    DialogueScript script, {
    Map<String, VoiceProfile> manual = const {},
    List<VoiceProfile>? pool,
    bool shuffle = false,
    int? seed,
  }) {
    final voices = List<VoiceProfile>.of(pool ?? VoiceProfile.presets);
    if (voices.isEmpty) {
      throw ArgumentError('Voice pool must not be empty');
    }
    if (shuffle) voices.shuffle(Random(seed));

    final assignment = <String, VoiceProfile>{...manual};
    var next = 0;
    for (final speaker in script.speakers) {
      if (assignment.containsKey(speaker)) continue;
      // Skip pool voices already taken by manual assignment when possible.
      VoiceProfile candidate;
      var attempts = 0;
      do {
        candidate = voices[next % voices.length];
        next++;
        attempts++;
      } while (assignment.values.any((v) => v.id == candidate.id) &&
          attempts < voices.length);
      assignment[speaker] = candidate;
    }

    return DialogueScript(
      rawText: script.rawText,
      lines: [
        for (final line in script.lines) line.withVoice(assignment[line.speaker]!),
      ],
    );
  }
}
