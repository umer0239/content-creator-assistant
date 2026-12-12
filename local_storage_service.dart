import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// All binary files live in the app sandbox. SQLite stores only relative paths.
class Store {
  Store._();
  static final instance = Store._();
  static const folders = ['profile', 'thumbnails', 'media', 'library'];
  late Directory root;

  Future<void> init() async {
    root = await getApplicationDocumentsDirectory();
    for (final f in folders) {
      Directory(p.join(root.path, f)).createSync(recursive: true);
    }
  }

  String abs(String rel) => p.join(root.path, rel);

  Future<String> copyIn(String srcPath, String folder) async {
    final base = p.basenameWithoutExtension(srcPath);
    final ext = p.extension(srcPath);
    final name = '${DateTime.now().microsecondsSinceEpoch}_$base$ext';
    await File(srcPath).copy(abs('$folder/$name'));
    return '$folder/$name';
  }

  Future<void> remove(String? rel) async {
    if (rel == null || rel.isEmpty) return;
    final f = File(abs(rel));
    if (await f.exists()) await f.delete();
  }

  Future<int> folderSize(String folder) async {
    final d = Directory(abs(folder));
    if (!await d.exists()) return 0;
    var n = 0;
    await for (final e in d.list(recursive: true)) {
      if (e is File) n += await e.length();
    }
    return n;
  }

  Future<int> fileSize(String rel) async {
    final f = File(abs(rel));
    return await f.exists() ? await f.length() : 0;
  }
}

String fmtBytes(int b) {
  if (b < 1024) return '$b B';
  if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(1)} KB';
  if (b < 1024 * 1024 * 1024) return '${(b / 1024 / 1024).toStringAsFixed(1)} MB';
  return '${(b / 1024 / 1024 / 1024).toStringAsFixed(2)} GB';
}
