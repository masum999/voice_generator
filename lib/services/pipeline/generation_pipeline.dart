import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants.dart';
import '../../models/generation.dart';
import '../../models/script_request.dart';
import '../../models/voice_profile.dart';
import '../audio/audio_stitcher.dart';
import '../audio/wav_codec.dart';
import '../llm/llm_engine.dart';
import '../llm/prompt_builder.dart';
import '../script/script_parser.dart';
import '../script/voice_assigner.dart';
import '../tts/tts_engine.dart';

/// Orchestrates the full flow:
/// topic → LLM → parse → voice assignment → per-line TTS → stitch → WAV file.
class GenerationPipeline {
  GenerationPipeline({
    required this.llm,
    required this.tts,
    this.promptBuilder = const PromptBuilder(),
    this.parser = const ScriptParser(),
    this.assigner = const VoiceAssigner(),
    this.stitcher = const AudioStitcher(),
    this.codec = const WavCodec(),
  });

  final LlmEngine llm;
  final TtsEngine tts;
  final PromptBuilder promptBuilder;
  final ScriptParser parser;
  final VoiceAssigner assigner;
  final AudioStitcher stitcher;
  final WavCodec codec;

  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
    llm.cancel();
  }

  /// Runs the pipeline, emitting progress. The final event carries
  /// [GenerationStage.done]; the result is returned via [onDone].
  Stream<GenerationProgress> run(
    ScriptRequest request, {
    Map<String, VoiceProfile> manualVoices = const {},
    List<VoiceProfile>? voicePool,
    bool shuffleVoices = false,
    required void Function(GenerationResult result) onDone,
  }) async* {
    _cancelled = false;

    // 1. Script generation (streamed).
    yield const GenerationProgress(
        stage: GenerationStage.generatingScript, message: 'Writing script…');
    final prompt = promptBuilder.buildScriptPrompt(request);
    final buffer = StringBuffer();
    await for (final token in llm.generate(prompt, maxTokens: 2048)) {
      if (_cancelled) {
        yield const GenerationProgress(stage: GenerationStage.cancelled);
        return;
      }
      buffer.write(token);
      yield GenerationProgress(
        stage: GenerationStage.generatingScript,
        fraction: 0.05,
        message: 'Writing script…',
        partialScript: buffer.toString(),
      );
    }

    // 2. Parse.
    yield const GenerationProgress(
        stage: GenerationStage.parsingScript, fraction: 0.3, message: 'Parsing…');
    var script = parser.parse(buffer.toString());
    if (script.isEmpty) {
      yield const GenerationProgress(
          stage: GenerationStage.error,
          message: 'The model produced no parseable dialogue. Try again.');
      return;
    }

    // 3. Assign voices.
    yield const GenerationProgress(
        stage: GenerationStage.assigningVoices,
        fraction: 0.32,
        message: 'Assigning voices…');
    script = assigner.assign(script,
        manual: manualVoices, pool: voicePool, shuffle: shuffleVoices);

    // 4. Per-line TTS.
    if (!tts.isReady) await tts.init();
    final segments = <PcmAudio>[];
    final gaps = <int>[];
    for (var i = 0; i < script.lines.length; i++) {
      if (_cancelled) {
        yield const GenerationProgress(stage: GenerationStage.cancelled);
        return;
      }
      final line = script.lines[i];
      yield GenerationProgress(
        stage: GenerationStage.synthesizingSpeech,
        fraction: 0.35 + 0.55 * (i / script.lines.length),
        message: 'Speaking line ${i + 1} of ${script.lines.length} '
            '(Speaker ${line.speaker})…',
        partialScript: script.rawText,
      );
      segments.add(await tts.synthesize(line.text, line.voice!));
      if (i < script.lines.length - 1) gaps.add(line.voice!.pauseMs);
    }

    // 5. Stitch and write the final WAV.
    yield GenerationProgress(
        stage: GenerationStage.stitchingAudio,
        fraction: 0.92,
        message: 'Stitching audio…',
        partialScript: script.rawText);
    final merged = stitcher.stitch(segments, gapsMs: gaps);

    final docs = await getApplicationDocumentsDirectory();
    final outDir = Directory(p.join(docs.path, AppConstants.audioDir));
    await outDir.create(recursive: true);
    final id = const Uuid().v4();
    final outPath = p.join(outDir.path, 'conversation_$id.wav');
    await File(outPath).writeAsBytes(codec.encode(merged));

    final result = GenerationResult(
      id: id,
      request: request,
      script: script,
      audioPath: outPath,
      createdAt: DateTime.now(),
      durationMs: merged.duration.inMilliseconds,
    );
    onDone(result);
    yield GenerationProgress(
        stage: GenerationStage.done,
        fraction: 1,
        message: 'Done',
        partialScript: script.rawText);
  }
}
