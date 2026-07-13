import 'dialogue.dart';
import 'script_request.dart';

enum GenerationStage {
  idle,
  generatingScript,
  parsingScript,
  assigningVoices,
  synthesizingSpeech,
  stitchingAudio,
  done,
  error,
  cancelled,
}

/// Progress snapshot emitted by the generation pipeline.
class GenerationProgress {
  const GenerationProgress({
    required this.stage,
    this.fraction = 0,
    this.message = '',
    this.partialScript = '',
  });

  final GenerationStage stage;

  /// 0.0–1.0 within the whole pipeline.
  final double fraction;
  final String message;

  /// Streaming LLM output so the UI can show the script as it is written.
  final String partialScript;
}

/// A completed generation stored in history.
class GenerationResult {
  const GenerationResult({
    required this.id,
    required this.request,
    required this.script,
    required this.audioPath,
    required this.createdAt,
    this.durationMs = 0,
  });

  final String id;
  final ScriptRequest request;
  final DialogueScript script;
  final String audioPath;
  final DateTime createdAt;
  final int durationMs;

  Map<String, dynamic> toJson() => {
        'id': id,
        'request': request.toJson(),
        'script': script.toJson(),
        'audioPath': audioPath,
        'createdAt': createdAt.toIso8601String(),
        'durationMs': durationMs,
      };

  factory GenerationResult.fromJson(Map<dynamic, dynamic> json) =>
      GenerationResult(
        id: json['id'] as String,
        request: ScriptRequest.fromJson(json['request'] as Map),
        script: DialogueScript.fromJson(json['script'] as Map),
        audioPath: json['audioPath'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        durationMs: json['durationMs'] as int? ?? 0,
      );
}
