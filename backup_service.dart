import 'dart:convert';
import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../data/app_database.dart';
import 'local_storage_service.dart';

class BackupService {
  /// Builds a portable .zip (database + files + manifest) and returns its path.
  static Future<String> export() async {
    final root = Store.instance.root;
    await AppDatabase.instance.close();
    final tmp = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final zipPath = p.join(tmp.path, 'creatorflow_backup_$stamp.zip');
    final files = <String>[];
    try {
      final enc = ZipFileEncoder();
      enc.create(zipPath);
      final dbf = File(AppDatabase.instance.path);
      if (await dbf.exists()) {
        // ignore: await_only_futures
        await enc.addFile(dbf, 'creatorflow.db');
      }
      for (final folder in Store.folders) {
        final dir = Directory(p.join(root.path, folder));
        if (!dir.existsSync()) continue;
        for (final e in dir.listSync(recursive: true)) {
          if (e is File) {
            final rel = p.relative(e.path, from: root.path).replaceAll('\\', '/');
            // ignore: await_only_futures
            await enc.addFile(e, 'files/$rel');
            files.add(rel);
          }
        }
      }
      final mf = File(p.join(tmp.path, 'manifest.json'));
      await mf.writeAsString(jsonEncode({
        'app': 'creatorflow',
        'version': 1,
        'created': DateTime.now().toIso8601String(),
        'files': files,
      }));
      // ignore: await_only_futures
      await enc.addFile(mf, 'manifest.json');
      enc.close();
    } finally {
      await AppDatabase.instance.db; // reopen
    }
    return zipPath;
  }

  /// Restores a backup. Returns false (and leaves data untouched) if invalid.
  static Future<bool> restore(String zipPath) async {
    final root = Store.instance.root;
    final tmp = await getTemporaryDirectory();
    final out = Directory(p.join(tmp.path, 'restore_${DateTime.now().millisecondsSinceEpoch}'));
    await out.create(recursive: true);
    final live = File(AppDatabase.instance.path);
    final bak = File('${live.path}.bak');
    try {
      await extractFileToDisk(zipPath, out.path);
      final mf = File(p.join(out.path, 'manifest.json'));
      final dbf = File(p.join(out.path, 'creatorflow.db'));
      if (!mf.existsSync() || !dbf.existsSync()) return false;
      final m = jsonDecode(await mf.readAsString());
      if (m is! Map || m['app'] != 'creatorflow') return false;

      // 1) stage new media next to the live folders
      for (final f in Store.folders) {
        final src = Directory(p.join(out.path, 'files', f));
        final stage = Directory(p.join(root.path, '$f.new'));
        if (stage.existsSync()) await stage.delete(recursive: true);
        await stage.create(recursive: true);
        if (src.existsSync()) await _copyDir(src, stage);
      }
      // 2) swap database
      await AppDatabase.instance.close();
      if (live.existsSync()) await live.copy(bak.path);
      await dbf.copy(live.path);
      try {
        final d = await AppDatabase.instance.db;
        await d.rawQuery('SELECT COUNT(*) FROM projects');
      } catch (_) {
        await AppDatabase.instance.close();
        if (bak.existsSync()) await bak.copy(live.path);
        await AppDatabase.instance.db;
        for (final f in Store.folders) {
          final stage = Directory(p.join(root.path, '$f.new'));
          if (stage.existsSync()) await stage.delete(recursive: true);
        }
        return false;
      }
      // 3) swap media folders
      for (final f in Store.folders) {
        final cur = Directory(p.join(root.path, f));
        final old = Directory(p.join(root.path, '$f.old'));
        final stage = Directory(p.join(root.path, '$f.new'));
        if (old.existsSync()) await old.delete(recursive: true);
        if (cur.existsSync()) await cur.rename(old.path);
        await stage.rename(cur.path);
        if (old.existsSync()) await old.delete(recursive: true);
      }
      if (bak.existsSync()) await bak.delete();
      return true;
    } catch (_) {
      await AppDatabase.instance.db;
      return false;
    } finally {
      try {
        await out.delete(recursive: true);
      } catch (_) {}
    }
  }

  static Future<void> _copyDir(Directory src, Directory dst) async {
    await for (final e in src.list(recursive: true)) {
      final rel = p.relative(e.path, from: src.path);
      if (e is File) {
        await Directory(p.dirname(p.join(dst.path, rel))).create(recursive: true);
        await e.copy(p.join(dst.path, rel));
      }
    }
  }
}
