import '../../models/dialogue.dart';

/// Parses raw LLM output into structured [DialogueScript] objects.
///
/// Accepts the canonical `Speaker A: text` format plus common variations
/// small models produce: `**Speaker A:**`, `SPEAKER A -`, `A:`, multi-line
/// continuations, and blank lines.
class ScriptParser {
  const ScriptParser();

  static final _speakerLine = RegExp(
    r'^\s*[*_#\->\s]*(?:speaker\s+)?([A-Za-z][A-Za-z0-9 _]{0,20}?)\s*[*_]*\s*[:\-–]\s*(.*)$',
    caseSensitive: false,
  );

  DialogueScript parse(String raw) {
    final lines = <DialogueLine>[];
    String? currentSpeaker;
    final buffer = StringBuffer();

    void flush() {
      final text = _clean(buffer.toString());
      final speaker = currentSpeaker;
      if (speaker != null && text.isNotEmpty) {
        lines.add(DialogueLine(speaker: speaker, text: text));
      }
      buffer.clear();
    }

    for (final rawLine in raw.split('\n')) {
      final line = rawLine.trimRight();
      final match = _speakerLine.firstMatch(line);
      if (match != null && _looksLikeSpeaker(match.group(1)!)) {
        flush();
        currentSpeaker = _normalizeSpeaker(match.group(1)!);
        buffer.write(match.group(2) ?? '');
      } else if (currentSpeaker != null && line.trim().isNotEmpty) {
        // Continuation of the previous speaker's line.
        buffer.write(' ${line.trim()}');
      }
    }
    flush();

    return DialogueScript(lines: lines, rawText: raw);
  }

  /// Rejects matches that are prose containing a colon (e.g. "Note: ...").
  bool _looksLikeSpeaker(String label) {
    final l = label.trim().toLowerCase();
    if (l.isEmpty || l.length > 20) return false;
    const rejected = {'note', 'topic', 'title', 'scene', 'rules', 'conversation', 'http', 'https'};
    return !rejected.contains(l);
  }

  String _normalizeSpeaker(String label) {
    final l = label.trim();
    // "Speaker A" and bare "A" both normalize to "A".
    return l.length == 1 ? l.toUpperCase() : l;
  }

  String _clean(String text) => text
      .replaceAll(RegExp(r'[*_#`]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
