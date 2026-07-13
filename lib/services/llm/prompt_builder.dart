import '../../models/script_request.dart';

/// Builds the dialogue-writing prompt for the local LLM.
///
/// The output format is constrained to `Speaker X:` lines so the parser can
/// split it deterministically regardless of which small model is used.
class PromptBuilder {
  const PromptBuilder();

  /// Speaker labels A, B, C, ... for [count] speakers.
  static List<String> speakerLabels(int count) =>
      List.generate(count, (i) => String.fromCharCode(65 + i));

  String buildScriptPrompt(ScriptRequest request) {
    final labels = speakerLabels(request.speakerCount);
    // ~150 spoken words per minute, split across the conversation.
    final targetWords = request.lengthMinutes * 150;
    final speakersList = labels.map((l) => 'Speaker $l').join(', ');

    return '''
You are a professional dialogue writer. Write a natural spoken conversation.

Topic: ${request.topic}
Language: ${request.language}
Tone: ${request.tone}
Participants: ${request.speakerCount} people ($speakersList)
Target length: about $targetWords words total (${request.lengthMinutes} minutes of speech).

Rules:
- Use EXACTLY this format for every line, nothing else:
Speaker A: <what they say>
Speaker B: <what they say>
- Every participant must speak several times.
- Lines must be natural spoken sentences (no stage directions, no markdown,
  no narration, no asterisks).
- Alternate speakers naturally; short reactions are fine.
- Start immediately with "Speaker A:" and end when the conversation concludes.

Conversation:
''';
  }
}
