import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/voice_profile.dart';
import '../../providers/providers.dart';

/// Shows voice presets and lets the user pin a voice to a speaker label
/// (manual assignment used by the next generation).
class VoiceManagerScreen extends ConsumerWidget {
  const VoiceManagerScreen({super.key});

  static const _speakerLabels = ['A', 'B', 'C', 'D', 'E', 'F'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pool = ref.watch(voicePoolProvider);
    final manual = ref.watch(manualVoiceAssignmentProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Voice Manager')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Manual speaker assignment',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const Text('Unassigned speakers get distinct voices automatically.'),
          const SizedBox(height: 8),
          for (final label in _speakerLabels)
            ListTile(
              leading: CircleAvatar(child: Text(label)),
              title: Text('Speaker $label'),
              trailing: DropdownButton<String?>(
                value: manual[label]?.id,
                hint: const Text('Auto'),
                items: [
                  const DropdownMenuItem<String?>(
                      value: null, child: Text('Auto')),
                  ...pool.map((v) =>
                      DropdownMenuItem<String?>(value: v.id, child: Text(v.name))),
                ],
                onChanged: (id) {
                  final next = {...manual};
                  if (id == null) {
                    next.remove(label);
                  } else {
                    next[label] = pool.firstWhere((v) => v.id == id);
                  }
                  ref.read(manualVoiceAssignmentProvider.notifier).state = next;
                },
              ),
            ),
          const Divider(height: 32),
          Text('Voice presets', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final voice in pool)
            Card(
              child: ListTile(
                leading: Icon(switch (voice.gender) {
                  VoiceGender.male => Icons.face,
                  VoiceGender.female => Icons.face_3,
                  VoiceGender.neutral => Icons.face_5,
                }),
                title: Text(voice.name),
                subtitle: Text(
                    'pitch ${voice.pitch} · speed ${voice.speed} · '
                    '${voice.emotion.name} · pause ${voice.pauseMs}ms'),
              ),
            ),
        ],
      ),
    );
  }
}
