# Voice Generator — Offline Multi-Speaker AI Speech

A Flutter app that generates entire multi-speaker conversations **fully offline**:
a local LLM writes the script, each speaker gets a distinct synthetic voice, the
speech segments are stitched into one audio file you can play, export, and share.

```
Topic → Local LLM → Script → Speaker parsing → Voice assignment
      → Offline TTS per line → Stitch (gaps/fades/crossfade) → final WAV
```

No cloud APIs. The network is used only if you choose to download a model from
the Model Manager; you can instead copy model files onto the device manually.

## Engines (swappable, auto-selected)

| Layer | Primary | Fallback (works out of the box) |
|---|---|---|
| Script (LLM) | llama.cpp via `llama_cpp_dart`, GGUF Q4_K_M (Qwen2.5 1.5B / Gemma 2 2B / Llama 3.2 1B) | Built-in template writer (`MockLlmEngine`) |
| Speech (TTS) | Piper/VITS ONNX via `sherpa_onnx` (multi-speaker, e.g. LibriTTS 904 voices) | Platform offline voices via `flutter_tts` |

`providers.dart` picks the best available engine at startup: install a GGUF
and/or Piper model in the Model Manager and the app upgrades itself automatically.

## Architecture

```
lib/
  core/                  theme, constants
  models/                DialogueLine/Script, VoiceProfile (+10 presets),
                         ScriptRequest, GenerationResult, ManagedModel catalog
  services/
    llm/                 LlmEngine (abstract) · LlamaLlmEngine · MockLlmEngine · PromptBuilder
    script/              ScriptParser ("Speaker A:" and variants) · VoiceAssigner
    tts/                 TtsEngine (abstract) · PiperTtsEngine · SystemTtsEngine
                         + emotion→prosody mapping (happy/angry/…)
    audio/               WavCodec (pure-Dart 16-bit WAV encode/decode, resample,
                         normalize, trim silence) · AudioStitcher (gaps, fades, crossfade)
    pipeline/            GenerationPipeline (streams progress, cancellable)
    storage/             HistoryRepository (Hive) · ModelManager (download/import/delete)
  providers/             Riverpod wiring + GenerationController state machine
  presentation/          GoRouter + Material 3 screens: Dashboard, Generate,
                         Voice Manager, History, Player, Model Manager, Settings
test/                    22 unit tests: parser, WAV codec, stitcher, assigner, pipeline
```

## Voice system

- 10 built-in presets (Young Male, Narrator, Teacher, Child, News Anchor, …),
  each with pitch, speed, emotion, pause style, and energy.
- 9 emotions mapped to prosody (speed/pitch/energy) for engines without native
  style control.
- Manual speaker→voice pinning, automatic distinct assignment, and random
  (seedable) shuffling; unlimited speakers cycle the pool.

## Running

```sh
flutter pub get
flutter run          # works immediately with the built-in fallbacks
```

Then open **Model Manager** to download a GGUF LLM and a Piper voice model for
full neural quality (one-time download; everything afterwards is offline).
On Windows, `flutter run` for plugins requires Developer Mode (symlinks).

Tests: `flutter test` · Analyzer: `flutter analyze`

## Platform notes

- **Android**: minSdk 29 (Android 10), 6 GB RAM recommended for the 1.5–2B
  GGUF models. `llama_cpp_dart` loads `libllama.so`; sherpa-onnx ships its
  Android binaries via the plugin.
- **iOS**: iOS 16+, A13 or newer. `flutter_tts.synthesizeToFile` produces CAF
  on iOS, so install a Piper model there (the Piper engine is pure ONNX and
  works identically on both platforms).
- Final output is 16-bit WAV. MP3/AAC/M4A export can be added by wiring an
  FFmpeg build (`ffmpeg_kit_flutter_new`) into `AudioStitcher`'s output step.

## Roadmap / extension points

- Voice cloning (OpenVoice / XTTS embeddings) behind the same `TtsEngine` interface.
- Streaming LLM→TTS (synthesize lines while later lines are still being written).
- Batch queue, background isolate generation, waveform view in the player.
