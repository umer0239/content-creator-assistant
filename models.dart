int wordCount(String s) {
  final t = s.trim();
  return t.isEmpty ? 0 : t.split(RegExp(r'\s+')).length;
}

class Project {
  Project({
    this.id,
    required this.title,
    this.summary = '',
    this.coreIdea = '',
    this.platforms = 'YouTube',
    this.niche = '',
    this.stage = 0,
    this.publishAt,
    this.publishedAt,
    this.targetMin = 5,
    this.script = '',
    this.thumbPath,
    this.thumbText = '',
    int? createdAt,
    int? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch,
        updatedAt = updatedAt ?? DateTime.now().millisecondsSinceEpoch;

  int? id;
  String title, summary, coreIdea, platforms, niche, script, thumbText;
  int stage, targetMin, createdAt, updatedAt;
  int? publishAt, publishedAt;
  String? thumbPath;

  List<String> get platformList => platforms.isEmpty ? [] : platforms.split('|');
  set platformList(List<String> l) => platforms = l.join('|');
  int get words => wordCount(script);
  bool get published => stage >= 3;

  factory Project.fromMap(Map<String, Object?> m) => Project(
        id: m['id'] as int,
        title: (m['title'] ?? '') as String,
        summary: (m['summary'] ?? '') as String,
        coreIdea: (m['core_idea'] ?? '') as String,
        platforms: (m['platforms'] ?? '') as String,
        niche: (m['niche'] ?? '') as String,
        stage: (m['stage'] ?? 0) as int,
        publishAt: m['publish_at'] as int?,
        publishedAt: m['published_at'] as int?,
        targetMin: (m['target_min'] ?? 5) as int,
        script: (m['script'] ?? '') as String,
        thumbPath: m['thumb_path'] as String?,
        thumbText: (m['thumb_text'] ?? '') as String,
        createdAt: (m['created_at'] ?? 0) as int,
        updatedAt: (m['updated_at'] ?? 0) as int,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'summary': summary,
        'core_idea': coreIdea,
        'platforms': platforms,
        'niche': niche,
        'stage': stage,
        'publish_at': publishAt,
        'published_at': publishedAt,
        'target_min': targetMin,
        'script': script,
        'thumb_path': thumbPath,
        'thumb_text': thumbText,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}

class Idea {
  Idea({this.id, required this.title, this.note = '', this.platform = '', required this.createdAt});
  final int? id;
  final String title, note, platform;
  final int createdAt;
  factory Idea.fromMap(Map<String, Object?> m) => Idea(
        id: m['id'] as int,
        title: (m['title'] ?? '') as String,
        note: (m['note'] ?? '') as String,
        platform: (m['platform'] ?? '') as String,
        createdAt: (m['created_at'] ?? 0) as int,
      );
}

class CheckItem {
  CheckItem({required this.id, required this.text, required this.done});
  final int id;
  final String text;
  bool done;
  factory CheckItem.fromMap(Map<String, Object?> m) =>
      CheckItem(id: m['id'] as int, text: (m['text'] ?? '') as String, done: (m['done'] ?? 0) == 1);
}

class MediaItem {
  MediaItem({required this.id, required this.path, required this.name, required this.size});
  final int id, size;
  final String path, name;
  factory MediaItem.fromMap(Map<String, Object?> m) => MediaItem(
      id: m['id'] as int,
      path: (m['path'] ?? '') as String,
      name: (m['name'] ?? '') as String,
      size: (m['size'] ?? 0) as int);
}

class LinkItem {
  LinkItem({required this.id, required this.title, required this.url});
  final int id;
  final String title, url;
  factory LinkItem.fromMap(Map<String, Object?> m) => LinkItem(
      id: m['id'] as int, title: (m['title'] ?? '') as String, url: (m['url'] ?? '') as String);
}

class LibItem {
  LibItem({required this.id, required this.name, required this.path, required this.size,
      required this.kind, required this.body, required this.createdAt});
  final int id, size, createdAt;
  final String name, path, kind, body;
  factory LibItem.fromMap(Map<String, Object?> m) => LibItem(
      id: m['id'] as int,
      name: (m['name'] ?? '') as String,
      path: (m['path'] ?? '') as String,
      size: (m['size'] ?? 0) as int,
      kind: (m['kind'] ?? 'file') as String,
      body: (m['body'] ?? '') as String,
      createdAt: (m['created_at'] ?? 0) as int);
}
