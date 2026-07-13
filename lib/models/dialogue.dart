import 'voice_profile.dart';

/// One line of dialogue attributed to a named speaker.
class DialogueLine {
  const DialogueLine({required this.speaker, required this.text, this.voice});

  /// Speaker label as parsed from the script, e.g. "A", "B", "Host".
  final String speaker;
  final String text;

  /// Voice assigned to this line; set during voice assignment.
  final VoiceProfile? voice;

  DialogueLine withVoice(VoiceProfile voice) =>
      DialogueLine(speaker: speaker, text: text, voice: voice);

  Map<String, dynamic> toJson() =>
      {'speaker': speaker, 'text': text, 'voice': voice?.toJson()};

  factory DialogueLine.fromJson(Map<dynamic, dynamic> json) => DialogueLine(
        speaker: json['speaker'] as String,
        text: json['text'] as String,
        voice: json['voice'] == null
            ? null
            : VoiceProfile.fromJson(json['voice'] as Map),
      );
}

/// A parsed multi-speaker script.
class DialogueScript {
  const DialogueScript({required this.lines, this.rawText = ''});

  final List<DialogueLine> lines;
  final String rawText;

  /// Distinct speaker labels in order of first appearance.
  List<String> get speakers {
    final seen = <String>{};
    return [
      for (final l in lines)
        if (seen.add(l.speaker)) l.speaker,
    ];
  }

  bool get isEmpty => lines.isEmpty;

  Map<String, dynamic> toJson() => {
        'rawText': rawText,
        'lines': [for (final l in lines) l.toJson()],
      };

  factory DialogueScript.fromJson(Map<dynamic, dynamic> json) => DialogueScript(
        rawText: json['rawText'] as String? ?? '',
        lines: [
          for (final l in (json['lines'] as List)) DialogueLine.fromJson(l as Map),
        ],
      );
}
