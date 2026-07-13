import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/managed_model.dart';
import '../../providers/providers.dart';

class ModelManagerScreen extends ConsumerStatefulWidget {
  const ModelManagerScreen({super.key});

  @override
  ConsumerState<ModelManagerScreen> createState() => _ModelManagerScreenState();
}

class _ModelManagerScreenState extends ConsumerState<ModelManagerScreen> {
  /// modelId → download fraction (0–1) while downloading.
  final Map<String, double> _downloading = {};

  Future<void> _download(ManagedModel model) async {
    final manager = ref.read(modelManagerProvider);
    setState(() => _downloading[model.id] = 0);
    try {
      await manager.download(model, onProgress: (f) {
        if (mounted) setState(() => _downloading[model.id] = f);
      });
      ref.invalidate(installedModelsProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Download failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _downloading.remove(model.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final installed = ref.watch(installedModelsProvider);
    final installedIds = installed.maybeWhen(
        data: (models) => models.map((m) => m.model.id).toSet(),
        orElse: () => <String>{});

    String size(int bytes) => bytes >= 1 << 30
        ? '${(bytes / (1 << 30)).toStringAsFixed(1)} GB'
        : '${(bytes / (1 << 20)).toStringAsFixed(0)} MB';

    return Scaffold(
      appBar: AppBar(title: const Text('Model Manager')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final kind in ModelKind.values) ...[
            Text(kind == ModelKind.llm ? 'Script models (LLM)' : 'Voice models (TTS)',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final model in ManagedModel.catalog.where((m) => m.kind == kind))
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(model.name,
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text('${size(model.sizeBytes)} · ${model.quantization} · '
                          'min ${model.minRamGb} GB RAM · '
                          '${model.languages.join(", ")} · v${model.version}'),
                      const SizedBox(height: 8),
                      if (_downloading.containsKey(model.id)) ...[
                        LinearProgressIndicator(value: _downloading[model.id]),
                        const SizedBox(height: 4),
                        Text('${(_downloading[model.id]! * 100).toStringAsFixed(0)}%'),
                      ] else if (installedIds.contains(model.id))
                        Row(children: [
                          const Icon(Icons.check_circle,
                              color: Colors.green, size: 18),
                          const SizedBox(width: 4),
                          const Text('Installed'),
                          const Spacer(),
                          TextButton.icon(
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Delete'),
                            onPressed: () async {
                              await ref
                                  .read(modelManagerProvider)
                                  .delete(model);
                              ref.invalidate(installedModelsProvider);
                            },
                          ),
                        ])
                      else
                        FilledButton.tonalIcon(
                          icon: const Icon(Icons.download),
                          label: const Text('Download'),
                          onPressed: () => _download(model),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
          ],
          const Card(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                  'Tip: you can also copy GGUF or Piper ONNX files manually '
                  'into the app documents folder under models/llm and '
                  'models/tts — no internet required.'),
            ),
          ),
        ],
      ),
    );
  }
}
