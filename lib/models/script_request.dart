/// User input describing the conversation to generate.
class ScriptRequest {
  const ScriptRequest({
    required this.topic,
    this.lengthMinutes = 2,
    this.speakerCount = 2,
    this.language = 'English',
    this.tone = 'Friendly',
  });

  final String topic;
  final int lengthMinutes;
  final int speakerCount;
  final String language;
  final String tone;

  Map<String, dynamic> toJson() => {
        'topic': topic,
        'lengthMinutes': lengthMinutes,
        'speakerCount': speakerCount,
        'language': language,
        'tone': tone,
      };

  factory ScriptRequest.fromJson(Map<dynamic, dynamic> json) => ScriptRequest(
        topic: json['topic'] as String,
        lengthMinutes: json['lengthMinutes'] as int? ?? 2,
        speakerCount: json['speakerCount'] as int? ?? 2,
        language: json['language'] as String? ?? 'English',
        tone: json['tone'] as String? ?? 'Friendly',
      );
}
