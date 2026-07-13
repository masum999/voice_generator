import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/managed_model.dart';
import '../../providers/providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final installed = ref.watch(installedModelsProvider);
    final history = ref.watch(historyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice Generator'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Create a conversation',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  const Text(
                      'Enter a topic and let the on-device AI write a script '
                      'and speak it with multiple voices — fully offline.'),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => context.push('/generate'),
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Generate'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          installed.when(
            data: (models) {
              final hasLlm = models.any((m) => m.model.kind == ModelKind.llm);
              final hasTts = models.any((m) => m.model.kind == ModelKind.tts);
              return Card(
                child: ListTile(
                  leading: Icon(
                    hasLlm && hasTts ? Icons.check_circle : Icons.info_outline,
                    color: hasLlm && hasTts ? Colors.green : null,
                  ),
                  title: Text(hasLlm && hasTts
                      ? 'AI models installed'
                      : 'Using built-in fallbacks'),
                  subtitle: Text([
                    hasLlm ? 'LLM: GGUF model ready' : 'LLM: template writer (install a GGUF model for real AI scripts)',
                    hasTts ? 'TTS: neural voices ready' : 'TTS: system voices (install a Piper model for neural voices)',
                  ].join('\n')),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/models'),
                ),
              );
            },
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('$e'),
          ),
          const SizedBox(height: 8),
          _NavTile(icon: Icons.record_voice_over, title: 'Voice Manager',
              subtitle: 'Presets, pitch, speed, emotion', route: '/voices'),
          _NavTile(icon: Icons.history, title: 'History',
              subtitle: history.maybeWhen(
                  data: (items) => items.length == 1
                      ? '1 generated conversation'
                      : '${items.length} generated conversations',
                  orElse: () => '…'),
              route: '/history'),
          _NavTile(icon: Icons.download_for_offline_outlined, title: 'Model Manager',
              subtitle: 'Download, import, delete models', route: '/models'),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({required this.icon, required this.title, required this.subtitle, required this.route});
  final IconData icon;
  final String title;
  final String subtitle;
  final String route;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(route),
        ),
      );
}
