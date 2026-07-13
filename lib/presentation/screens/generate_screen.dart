import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/generation.dart';
import '../../models/script_request.dart';
import '../../providers/providers.dart';

/// Topic form + live generation progress with streaming script preview.
class GenerateScreen extends ConsumerStatefulWidget {
  const GenerateScreen({super.key});

  @override
  ConsumerState<GenerateScreen> createState() => _GenerateScreenState();
}

class _GenerateScreenState extends ConsumerState<GenerateScreen> {
  final _topic = TextEditingController();
  int _minutes = 2;
  int _speakers = 2;
  String _language = 'English';
  String _tone = 'Friendly';

  static const _languages = ['English', 'Spanish', 'French', 'German', 'Hindi', 'Bengali', 'Arabic', 'Chinese'];
  static const _tones = ['Friendly', 'Professional', 'Funny', 'Educational', 'Dramatic', 'Calm'];

  @override
  void dispose() {
    _topic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(generationControllerProvider);
    final running = progress.stage != GenerationStage.idle &&
        progress.stage != GenerationStage.done &&
        progress.stage != GenerationStage.error &&
        progress.stage != GenerationStage.cancelled;

    return Scaffold(
      appBar: AppBar(title: const Text('Generate Conversation')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _topic,
            decoration: const InputDecoration(
              labelText: 'Topic',
              hintText: 'e.g. Benefits of drinking water',
            ),
            enabled: !running,
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _minutes,
                decoration: const InputDecoration(labelText: 'Length (min)'),
                items: [1, 2, 3, 5, 10]
                    .map((m) => DropdownMenuItem(value: m, child: Text('$m')))
                    .toList(),
                onChanged: running ? null : (v) => setState(() => _minutes = v!),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _speakers,
                decoration: const InputDecoration(labelText: 'Speakers'),
                items: [2, 3, 4, 5, 6]
                    .map((s) => DropdownMenuItem(value: s, child: Text('$s')))
                    .toList(),
                onChanged: running ? null : (v) => setState(() => _speakers = v!),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _language,
                decoration: const InputDecoration(labelText: 'Language'),
                items: _languages
                    .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                    .toList(),
                onChanged: running ? null : (v) => setState(() => _language = v!),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _tone,
                decoration: const InputDecoration(labelText: 'Tone'),
                items: _tones
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: running ? null : (v) => setState(() => _tone = v!),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          SwitchListTile(
            title: const Text('Random voice assignment'),
            value: ref.watch(shuffleVoicesProvider),
            onChanged: running
                ? null
                : (v) => ref.read(shuffleVoicesProvider.notifier).state = v,
          ),
          const SizedBox(height: 8),
          if (!running)
            FilledButton.icon(
              icon: const Icon(Icons.play_arrow),
              label: const Text('Generate'),
              onPressed: () {
                if (_topic.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter a topic')));
                  return;
                }
                ref.read(generationControllerProvider.notifier).start(
                      ScriptRequest(
                        topic: _topic.text.trim(),
                        lengthMinutes: _minutes,
                        speakerCount: _speakers,
                        language: _language,
                        tone: _tone,
                      ),
                    );
              },
            )
          else
            OutlinedButton.icon(
              icon: const Icon(Icons.stop),
              label: const Text('Cancel'),
              onPressed: () =>
                  ref.read(generationControllerProvider.notifier).cancel(),
            ),
          const SizedBox(height: 16),
          if (progress.stage != GenerationStage.idle) ...[
            LinearProgressIndicator(
                value: running ? progress.fraction : null),
            const SizedBox(height: 8),
            Text(progress.message,
                style: Theme.of(context).textTheme.bodySmall),
            if (progress.stage == GenerationStage.error)
              Text(progress.message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            if (progress.stage == GenerationStage.done)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: FilledButton.icon(
                  icon: const Icon(Icons.headphones),
                  label: const Text('Open in player'),
                  onPressed: () {
                    final result = ref
                        .read(generationControllerProvider.notifier)
                        .lastResult;
                    if (result != null) context.push('/player/${result.id}');
                  },
                ),
              ),
            if (progress.partialScript.isNotEmpty) ...[
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(progress.partialScript,
                      style: Theme.of(context).textTheme.bodySmall),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
