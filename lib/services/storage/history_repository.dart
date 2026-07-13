import 'dart:convert';
import 'dart:io';

import 'package:hive_ce/hive.dart';

import '../../core/constants.dart';
import '../../models/generation.dart';

/// Persists completed generations (script + audio path) in Hive.
class HistoryRepository {
  HistoryRepository(this._box);

  final Box<String> _box;

  static Future<HistoryRepository> open() async =>
      HistoryRepository(await Hive.openBox<String>(AppConstants.historyBox));

  List<GenerationResult> getAll() {
    final items = <GenerationResult>[
      for (final raw in _box.values)
        GenerationResult.fromJson(jsonDecode(raw) as Map),
    ];
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<void> save(GenerationResult result) =>
      _box.put(result.id, jsonEncode(result.toJson()));

  /// Deletes the entry and its audio file.
  Future<void> delete(String id) async {
    final raw = _box.get(id);
    if (raw != null) {
      final result = GenerationResult.fromJson(jsonDecode(raw) as Map);
      final file = File(result.audioPath);
      if (await file.exists()) await file.delete();
    }
    await _box.delete(id);
  }
}
