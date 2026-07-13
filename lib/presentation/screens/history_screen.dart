import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/providers.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: history.when(
        data: (items) => items.isEmpty
            ? const Center(child: Text('No conversations generated yet'))
            : ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final item = items[i];
                  return ListTile(
                    leading: const Icon(Icons.graphic_eq),
                    title: Text(item.request.topic),
                    subtitle: Text(
                        '${item.script.speakers.length} speakers · '
                        '${(item.durationMs / 1000).toStringAsFixed(0)}s · '
                        '${item.createdAt.toLocal().toString().substring(0, 16)}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final repo =
                            await ref.read(historyRepositoryProvider.future);
                        await repo.delete(item.id);
                        ref.read(historyVersionProvider.notifier).state++;
                      },
                    ),
                    onTap: () => context.push('/player/${item.id}'),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
      ),
    );
  }
}
