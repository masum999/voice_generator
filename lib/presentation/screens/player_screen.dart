import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/generation.dart';
import '../../providers/providers.dart';

/// Playback of a generated conversation: seek, speed, repeat, share/export.
class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key, required this.resultId});

  final String resultId;

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  final _player = AudioPlayer();
  GenerationResult? _result;
  double _speed = 1.0;
  bool _loop = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final history = await ref.read(historyProvider.future);
    final result = history.where((r) => r.id == widget.resultId).firstOrNull;
    if (result == null || !mounted) return;
    setState(() => _result = result);
    await _player.setFilePath(result.audioPath);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: AppBar(
        title: Text(result?.request.topic ?? 'Player'),
        actions: [
          if (result != null)
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: () => Share.shareXFiles(
                [XFile(result.audioPath)],
                text: result.request.topic,
              ),
            ),
        ],
      ),
      body: result == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    StreamBuilder<Duration>(
                      stream: _player.positionStream,
                      builder: (context, snapshot) {
                        final pos = snapshot.data ?? Duration.zero;
                        final total = _player.duration ?? Duration.zero;
                        return Column(children: [
                          Slider(
                            value: pos.inMilliseconds
                                .clamp(0, total.inMilliseconds)
                                .toDouble(),
                            max: total.inMilliseconds.toDouble().clamp(1, double.infinity),
                            onChanged: (v) => _player
                                .seek(Duration(milliseconds: v.round())),
                          ),
                          Text('${_fmt(pos)} / ${_fmt(total)}'),
                        ]);
                      },
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: Icon(_loop ? Icons.repeat_on : Icons.repeat),
                          onPressed: () {
                            setState(() => _loop = !_loop);
                            _player.setLoopMode(
                                _loop ? LoopMode.one : LoopMode.off);
                          },
                        ),
                        StreamBuilder<PlayerState>(
                          stream: _player.playerStateStream,
                          builder: (context, snapshot) {
                            final playing = snapshot.data?.playing ?? false;
                            return IconButton.filled(
                              iconSize: 40,
                              icon: Icon(
                                  playing ? Icons.pause : Icons.play_arrow),
                              onPressed: () async {
                                if (playing) {
                                  await _player.pause();
                                } else {
                                  if (_player.processingState ==
                                      ProcessingState.completed) {
                                    await _player.seek(Duration.zero);
                                  }
                                  await _player.play();
                                }
                              },
                            );
                          },
                        ),
                        PopupMenuButton<double>(
                          icon: Text('${_speed}x'),
                          onSelected: (v) {
                            setState(() => _speed = v);
                            _player.setSpeed(v);
                          },
                          itemBuilder: (_) => [0.75, 1.0, 1.25, 1.5, 2.0]
                              .map((s) => PopupMenuItem(
                                  value: s, child: Text('${s}x')))
                              .toList(),
                        ),
                      ],
                    ),
                  ]),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: result.script.lines.length,
                    itemBuilder: (context, i) {
                      final line = result.script.lines[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                                radius: 14, child: Text(line.speaker)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(line.voice?.name ?? line.speaker,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall),
                                  Text(line.text),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  String _fmt(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
}
