import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import '../../core/constants.dart';
import '../../providers/providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final llm = ref.watch(llmEngineProvider);
    final tts = ref.watch(ttsEngineProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('System'), icon: Icon(Icons.brightness_auto)),
              ButtonSegment(value: 1, label: Text('Light'), icon: Icon(Icons.light_mode)),
              ButtonSegment(value: 2, label: Text('Dark'), icon: Icon(Icons.dark_mode)),
            ],
            selected: {themeMode},
            onSelectionChanged: (selection) => _setTheme(ref, selection.first),
          ),
          const Divider(height: 32),
          Text('Active engines', style: Theme.of(context).textTheme.titleMedium),
          ListTile(
            leading: const Icon(Icons.psychology_outlined),
            title: const Text('Script engine'),
            subtitle: Text(llm.maybeWhen(
                data: (e) => e.name, orElse: () => 'Loading…')),
          ),
          ListTile(
            leading: const Icon(Icons.record_voice_over_outlined),
            title: const Text('Speech engine'),
            subtitle: Text(tts.maybeWhen(
                data: (e) => e.name, orElse: () => 'Loading…')),
          ),
        ],
      ),
    );
  }

  void _setTheme(WidgetRef ref, int mode) {
    ref.read(themeModeProvider.notifier).state = mode;
    Hive.box<String>(AppConstants.settingsBox).put('themeMode', '$mode');
  }
}
