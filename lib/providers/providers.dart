import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import '../core/constants.dart';
import '../models/generation.dart';
import '../models/managed_model.dart';
import '../models/script_request.dart';
import '../models/voice_profile.dart';
import '../services/llm/llama_llm_engine.dart';
import '../services/llm/llm_engine.dart';
import '../services/llm/mock_llm_engine.dart';
import '../services/pipeline/generation_pipeline.dart';
import '../services/storage/history_repository.dart';
import '../services/storage/model_manager.dart';
import '../services/tts/piper_tts_engine.dart';
import '../services/tts/system_tts_engine.dart';
import '../services/tts/tts_engine.dart';

final modelManagerProvider = Provider<ModelManager>((ref) => ModelManager());

final installedModelsProvider =
    FutureProvider<List<InstalledModel>>((ref) => ref.watch(modelManagerProvider).installed());

/// Picks the best available LLM engine: llama.cpp when a GGUF is installed,
/// otherwise the built-in template writer so the app works out of the box.
final llmEngineProvider = FutureProvider<LlmEngine>((ref) async {
  final installed = await ref.watch(installedModelsProvider.future);
  final llmModels = installed.where((m) => m.model.kind == ModelKind.llm).toList();
  if (llmModels.isNotEmpty) {
    final engine = LlamaLlmEngine();
    try {
      await engine.load(llmModels.first.path);
      ref.onDispose(engine.dispose);
      return engine;
    } catch (_) {
      await engine.dispose();
      // Fall through to the mock so the app never dead-ends.
    }
  }
  final mock = MockLlmEngine();
  await mock.load('');
  return mock;
});

/// Picks the best available TTS engine: Piper/VITS when a model is installed,
/// otherwise the platform's offline system voices.
final ttsEngineProvider = FutureProvider<TtsEngine>((ref) async {
  final installed = await ref.watch(installedModelsProvider.future);
  final ttsModels = installed.where((m) => m.model.kind == ModelKind.tts).toList();
  if (ttsModels.isNotEmpty) {
    final engine = PiperTtsEngine(modelPath: ttsModels.first.path);
    try {
      await engine.init();
      ref.onDispose(engine.dispose);
      return engine;
    } catch (_) {
      await engine.dispose();
    }
  }
  final system = SystemTtsEngine();
  await system.init();
  ref.onDispose(system.dispose);
  return system;
});

final historyRepositoryProvider =
    FutureProvider<HistoryRepository>((ref) => HistoryRepository.open());

final historyProvider = FutureProvider<List<GenerationResult>>((ref) async {
  final repo = await ref.watch(historyRepositoryProvider.future);
  ref.watch(historyVersionProvider); // invalidated after each save/delete
  return repo.getAll();
});

final historyVersionProvider = StateProvider<int>((ref) => 0);

/// Voice pool: built-in presets (custom profiles can be appended later).
final voicePoolProvider =
    Provider<List<VoiceProfile>>((ref) => VoiceProfile.presets);

/// Manual speaker→voice assignments chosen on the voice assignment screen.
final manualVoiceAssignmentProvider =
    StateProvider<Map<String, VoiceProfile>>((ref) => {});

final shuffleVoicesProvider = StateProvider<bool>((ref) => false);

/// State machine for a running generation.
class GenerationController extends StateNotifier<GenerationProgress> {
  GenerationController(this._ref)
      : super(const GenerationProgress(stage: GenerationStage.idle));

  final Ref _ref;
  GenerationPipeline? _pipeline;
  StreamSubscription<GenerationProgress>? _sub;
  GenerationResult? lastResult;

  Future<void> start(ScriptRequest request) async {
    await _sub?.cancel();
    final llm = await _ref.read(llmEngineProvider.future);
    final tts = await _ref.read(ttsEngineProvider.future);
    _pipeline = GenerationPipeline(llm: llm, tts: tts);

    final stream = _pipeline!.run(
      request,
      manualVoices: _ref.read(manualVoiceAssignmentProvider),
      voicePool: _ref.read(voicePoolProvider),
      shuffleVoices: _ref.read(shuffleVoicesProvider),
      onDone: (result) async {
        lastResult = result;
        final repo = await _ref.read(historyRepositoryProvider.future);
        await repo.save(result);
        _ref.read(historyVersionProvider.notifier).state++;
      },
    );
    _sub = stream.listen(
      (progress) => state = progress,
      onError: (Object e) => state = GenerationProgress(
          stage: GenerationStage.error, message: e.toString()),
    );
  }

  void cancel() => _pipeline?.cancel();

  void reset() {
    _sub?.cancel();
    lastResult = null;
    state = const GenerationProgress(stage: GenerationStage.idle);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final generationControllerProvider =
    StateNotifierProvider<GenerationController, GenerationProgress>(
        (ref) => GenerationController(ref));

/// Theme mode persisted in the settings box (0 system, 1 light, 2 dark).
final themeModeProvider = StateProvider<int>((ref) {
  final box = Hive.box<String>(AppConstants.settingsBox);
  return int.tryParse(box.get('themeMode') ?? '0') ?? 0;
});
