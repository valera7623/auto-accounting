import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

/// Хранит снимки внутри каталога документов и возвращает относительный путь.
class PhotoStorage {
  Future<String> save(XFile file) async {
    final root = await getApplicationDocumentsDirectory();
    final folder = Directory(path.join(root.path, 'photos'));
    await folder.create(recursive: true);

    final filename =
        '${DateTime.now().microsecondsSinceEpoch}${_extensionOf(file)}';
    final destination = File(path.join(folder.path, filename));
    await destination.writeAsBytes(await file.readAsBytes(), flush: true);
    return path.join('photos', filename);
  }

  Future<File?> resolve(String relativePath) async {
    final file = File(await absolutePath(relativePath));
    if (await file.exists()) return file;
    return null;
  }

  Future<void> delete(String? relativePath) async {
    if (relativePath == null || relativePath.isEmpty) return;
    final file = File(await absolutePath(relativePath));
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<String> absolutePath(String relativePath) async {
    final root = await getApplicationDocumentsDirectory();
    return path.join(root.path, relativePath);
  }
}

String _extensionOf(XFile file) {
  final raw = path
      .extension(file.name.isNotEmpty ? file.name : file.path)
      .toLowerCase();
  const allowed = {'.jpg', '.jpeg', '.png', '.webp', '.heic'};
  if (allowed.contains(raw)) return raw;
  return '.jpg';
}

final photoStorageProvider = Provider<PhotoStorage>((ref) => PhotoStorage());

final storedFileProvider = FutureProvider.autoDispose.family<File?, String>((
  ref,
  relativePath,
) {
  return ref.watch(photoStorageProvider).resolve(relativePath);
});
