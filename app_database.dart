import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../services/local_storage_service.dart';

class AppDatabase {
  AppDatabase._();
  static final instance = AppDatabase._();
  Future<Database>? _opening;

  String get path => p.join(Store.instance.root.path, 'creatorflow.db');

  Future<Database> get db => _opening ??= _open();

  Future<Database> _open() => openDatabase(
        path,
        version: 1,
        onConfigure: (d) async => d.execute('PRAGMA foreign_keys = ON'),
        onCreate: _create,
      );

  Future<void> close() async {
    final o = _opening;
    _opening = null;
    if (o != null) await (await o).close();
  }

  static Future<void> _create(Database d, int v) async {
    await d.execute('''CREATE TABLE projects(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL DEFAULT '',
      summary TEXT NOT NULL DEFAULT '',
      core_idea TEXT NOT NULL DEFAULT '',
      platforms TEXT NOT NULL DEFAULT 'YouTube',
      niche TEXT NOT NULL DEFAULT '',
      stage INTEGER NOT NULL DEFAULT 0,
      publish_at INTEGER,
      published_at INTEGER,
      target_min INTEGER NOT NULL DEFAULT 5,
      script TEXT NOT NULL DEFAULT '',
      thumb_path TEXT,
      thumb_text TEXT NOT NULL DEFAULT '',
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL)''');
    await d.execute('''CREATE TABLE checklist(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      project_id INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
      text TEXT NOT NULL, done INTEGER NOT NULL DEFAULT 0, sort INTEGER NOT NULL DEFAULT 0)''');
    await d.execute('''CREATE TABLE media(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      project_id INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
      path TEXT NOT NULL, name TEXT NOT NULL, size INTEGER NOT NULL DEFAULT 0)''');
    await d.execute('''CREATE TABLE links(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      project_id INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
      title TEXT NOT NULL, url TEXT NOT NULL)''');
    await d.execute('''CREATE TABLE descriptions(
      project_id INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
      platform TEXT NOT NULL, text TEXT NOT NULL DEFAULT '',
      PRIMARY KEY(project_id, platform))''');
    await d.execute('''CREATE TABLE ideas(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL, note TEXT NOT NULL DEFAULT '',
      platform TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL)''');
    await d.execute('''CREATE TABLE library(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL, path TEXT NOT NULL DEFAULT '',
      size INTEGER NOT NULL DEFAULT 0, kind TEXT NOT NULL DEFAULT 'file',
      body TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL)''');
    await d.execute('CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
  }
}
