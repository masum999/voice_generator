import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/constants.dart';
import '../../models/managed_model.dart';

/// State of a catalog model on this device.
class InstalledModel {
  const InstalledModel({required this.model, required this.path, required this.sizeBytes});
  final ManagedModel model;
  final String path;
  final int sizeBytes;
}

/// Downloads, imports, lists, and deletes on-device models. Downloading is
/// the only feature that touches the network; everything else — and the whole
/// generation pipeline — is offline.
class ModelManager {
  ModelManager({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  Future<Directory> _dirFor(ModelKind kind) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(
        docs.path,
        kind == ModelKind.llm
            ? AppConstants.llmModelsDir
            : AppConstants.ttsModelsDir));
    await dir.create(recursive: true);
    return dir;
  }

  Future<String?> pathFor(ManagedModel model) async {
    final dir = await _dirFor(model.kind);
    final file = File(p.join(dir.path, model.fileName));
    return await file.exists() ? file.path : null;
  }

  Future<List<InstalledModel>> installed() async {
    final result = <InstalledModel>[];
    for (final model in ManagedModel.catalog) {
      final path = await pathFor(model);
      if (path != null) {
        result.add(InstalledModel(
            model: model, path: path, sizeBytes: await File(path).length()));
      }
    }
    return result;
  }

  /// Downloads [model] (and its extra files) reporting 0–1 progress.
  /// Downloads go to a `.part` file first so interrupted downloads never
  /// leave a corrupt model behind.
  Future<String> download(
    ManagedModel model, {
    void Function(double fraction)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final url = model.url;
    if (url == null) {
      throw StateError('${model.name} has no download URL; import it manually.');
    }
    final dir = await _dirFor(model.kind);
    final target = p.join(dir.path, model.fileName);

    await _dio.download(
      url,
      '$target.part',
      cancelToken: cancelToken,
      onReceiveProgress: (received, total) {
        if (total > 0) onProgress?.call(received / total);
      },
    );
    await File('$target.part').rename(target);

    for (final entry in model.extraFiles.entries) {
      final extraTarget = p.join(dir.path, entry.key);
      await _dio.download(entry.value, '$extraTarget.part', cancelToken: cancelToken);
      await File('$extraTarget.part').rename(extraTarget);
    }
    return target;
  }

  /// Copies a user-provided local model file into the models directory.
  Future<String> import(String sourcePath, ModelKind kind) async {
    final dir = await _dirFor(kind);
    final target = p.join(dir.path, p.basename(sourcePath));
    await File(sourcePath).copy(target);
    return target;
  }

  Future<void> delete(ManagedModel model) async {
    final dir = await _dirFor(model.kind);
    for (final name in [model.fileName, ...model.extraFiles.keys]) {
      final file = File(p.join(dir.path, name));
      if (await file.exists()) await file.delete();
    }
  }

  /// Total bytes used by all installed models.
  Future<int> storageUsed() async {
    var total = 0;
    for (final kind in ModelKind.values) {
      final dir = await _dirFor(kind);
      await for (final entity in dir.list(recursive: true)) {
        if (entity is File) total += await entity.length();
      }
    }
    return total;
  }
}
