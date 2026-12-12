import 'package:sqflite/sqflite.dart';
import '../services/local_storage_service.dart';
import '../services/notification_service.dart';
import 'app_database.dart';
import 'models.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;
Future<Database> get _d => AppDatabase.instance.db;

class Repo {
  static final projects = ProjectRepo();
  static final ideas = IdeaRepo();
  static final checklist = ChecklistRepo();
  static final media = MediaRepo();
  static final links = LinkRepo();
  static final descriptions = DescRepo();
  static final library = LibraryRepo();
  static final settings = SettingsRepo();
}

class ProjectRepo {
  Future<List<Project>> all() async {
    final r = await (await _d).query('projects', orderBy: 'updated_at DESC');
    return r.map(Project.fromMap).toList();
  }

  Future<Project?> get(int id) async {
    final r = await (await _d).query('projects', where: 'id=?', whereArgs: [id], limit: 1);
    return r.isEmpty ? null : Project.fromMap(r.first);
  }

  Future<int> create(Project p, {List<String> checklist = const []}) async {
    final d = await _d;
    p.createdAt = _now();
    p.updatedAt = _now();
    final id = await d.insert('projects', p.toMap()..remove('id'));
    for (var i = 0; i < checklist.length; i++) {
      await d.insert('checklist', {'project_id': id, 'text': checklist[i], 'done': 0, 'sort': i});
    }
    await Notifs.instance.sync();
    return id;
  }

  Future<void> update(Project p, {bool notifs = false}) async {
    p.updatedAt = _now();
    await (await _d).update('projects', p.toMap()..remove('id'), where: 'id=?', whereArgs: [p.id]);
    if (notifs) await Notifs.instance.sync();
  }

  Future<void> delete(int id) async {
    final d = await _d;
    final p = await get(id);
    final media = await d.query('media', where: 'project_id=?', whereArgs: [id]);
    await d.delete('projects', where: 'id=?', whereArgs: [id]);
    await Store.instance.remove(p?.thumbPath);
    for (final m in media) {
      await Store.instance.remove(m['path'] as String?);
    }
    await Notifs.instance.sync();
  }

  Future<int> duplicate(int id, String suffix) async {
    final p = await get(id);
    if (p == null) return id;
    final items = await Repo.checklist.list(id);
    final copy = Project(
      title: '${p.title} $suffix',
      summary: p.summary,
      coreIdea: p.coreIdea,
      platforms: p.platforms,
      niche: p.niche,
      targetMin: p.targetMin,
      script: p.script,
    );
    return create(copy, checklist: items.map((e) => e.text).toList());
  }
}

class IdeaRepo {
  Future<List<Idea>> all() async {
    final r = await (await _d).query('ideas', orderBy: 'created_at DESC');
    return r.map(Idea.fromMap).toList();
  }

  Future<void> add(String title, String note, String platform) async => (await _d)
      .insert('ideas', {'title': title, 'note': note, 'platform': platform, 'created_at': _now()});

  Future<void> delete(int id) async => (await _d).delete('ideas', where: 'id=?', whereArgs: [id]);

  Future<int> toProject(Idea i, List<String> checklist) async {
    final id = await Repo.projects.create(
        Project(
            title: i.title,
            summary: i.note,
            coreIdea: i.note,
            platforms: i.platform.isEmpty ? 'YouTube' : i.platform),
        checklist: checklist);
    await delete(i.id!);
    return id;
  }
}

class ChecklistRepo {
  Future<List<CheckItem>> list(int pid) async {
    final r = await (await _d)
        .query('checklist', where: 'project_id=?', whereArgs: [pid], orderBy: 'sort, id');
    return r.map(CheckItem.fromMap).toList();
  }

  Future<void> add(int pid, String text) async => (await _d)
      .insert('checklist', {'project_id': pid, 'text': text, 'done': 0, 'sort': _now() ~/ 1000});

  Future<void> setDone(int id, bool v) async =>
      (await _d).update('checklist', {'done': v ? 1 : 0}, where: 'id=?', whereArgs: [id]);

  Future<void> delete(int id) async =>
      (await _d).delete('checklist', where: 'id=?', whereArgs: [id]);
}

class MediaRepo {
  Future<List<MediaItem>> list(int pid) async {
    final r = await (await _d).query('media', where: 'project_id=?', whereArgs: [pid], orderBy: 'id DESC');
    return r.map(MediaItem.fromMap).toList();
  }

  Future<void> add(int pid, String path, String name, int size) async => (await _d)
      .insert('media', {'project_id': pid, 'path': path, 'name': name, 'size': size});

  Future<void> delete(MediaItem m) async {
    await (await _d).delete('media', where: 'id=?', whereArgs: [m.id]);
    await Store.instance.remove(m.path);
  }
}

class LinkRepo {
  Future<List<LinkItem>> list(int pid) async {
    final r = await (await _d).query('links', where: 'project_id=?', whereArgs: [pid], orderBy: 'id DESC');
    return r.map(LinkItem.fromMap).toList();
  }

  Future<void> add(int pid, String title, String url) async =>
      (await _d).insert('links', {'project_id': pid, 'title': title, 'url': url});

  Future<void> delete(int id) async => (await _d).delete('links', where: 'id=?', whereArgs: [id]);
}

class DescRepo {
  Future<String> get(int pid, String platform) async {
    final r = await (await _d)
        .query('descriptions', where: 'project_id=? AND platform=?', whereArgs: [pid, platform]);
    return r.isEmpty ? '' : (r.first['text'] ?? '') as String;
  }

  Future<void> set(int pid, String platform, String text) async => (await _d).insert(
      'descriptions', {'project_id': pid, 'platform': platform, 'text': text},
      conflictAlgorithm: ConflictAlgorithm.replace);
}

class LibraryRepo {
  Future<List<LibItem>> all() async {
    final r = await (await _d).query('library', orderBy: 'created_at DESC');
    return r.map(LibItem.fromMap).toList();
  }

  Future<void> addFile(String name, String path, int size, String kind) async =>
      (await _d).insert('library',
          {'name': name, 'path': path, 'size': size, 'kind': kind, 'body': '', 'created_at': _now()});

  Future<void> addNote(String title, String body) async => (await _d).insert('library',
      {'name': title, 'path': '', 'size': 0, 'kind': 'note', 'body': body, 'created_at': _now()});

  Future<void> updateNote(int id, String title, String body) async =>
      (await _d).update('library', {'name': title, 'body': body}, where: 'id=?', whereArgs: [id]);

  Future<void> delete(LibItem i) async {
    await (await _d).delete('library', where: 'id=?', whereArgs: [i.id]);
    await Store.instance.remove(i.path);
  }
}

class SettingsRepo {
  Future<Map<String, String>> all() async {
    final r = await (await _d).query('settings');
    return {for (final m in r) m['key'] as String: m['value'] as String};
  }

  Future<void> set(String k, String v) async => (await _d)
      .insert('settings', {'key': k, 'value': v}, conflictAlgorithm: ConflictAlgorithm.replace);
}
