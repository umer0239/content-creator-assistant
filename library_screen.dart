import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as pth;
import 'package:share_plus/share_plus.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../../services/local_storage_service.dart';
import '../home/quick_create.dart';

class _Tpl {
  const _Tpl(this.key, this.en, this.am);
  final String key, en, am;
}

const _templates = [
  _Tpl('tutorial',
      '[HOOK]\nIn the next few minutes you will learn how to ___ — even if you are a complete beginner.\n\n[MAIN BODY]\nStep 1: ___\nStep 2: ___\nStep 3: ___\n[PAUSE]\nCommon mistake to avoid: ___\n\n[OUTRO]\nQuick recap: ___. If this helped, follow for the next lesson.',
      '[HOOK]\nበሚቀጥሉት ጥቂት ደቂቃዎች ውስጥ ___ እንዴት እንደሚደረግ ትማራላችሁ — ጀማሪ ብትሆኑም።\n\n[MAIN BODY]\nደረጃ 1: ___\nደረጃ 2: ___\nደረጃ 3: ___\n[PAUSE]\nማስወገድ ያለባችሁ የተለመደ ስህተት: ___\n\n[OUTRO]\nአጭር ማጠቃለያ: ___። ይህ ከጠቀማችሁ ቀጣዩን ትምህርት ለማግኘት ተከተሉን።'),
  _Tpl('story',
      '[HOOK]\nThree years ago, I ___.\n\n[MAIN BODY]\nThe problem: ___\nThe turning point: ___\nWhat I did: ___\n[PAUSE]\nThe result: ___\n\n[OUTRO]\nThe lesson: ___. What would you have done?',
      '[HOOK]\nከሦስት ዓመት በፊት እኔ ___።\n\n[MAIN BODY]\nችግሩ: ___\nየለውጡ ነጥብ: ___\nያደረግሁት: ___\n[PAUSE]\nውጤቱ: ___\n\n[OUTRO]\nየተማርኩት: ___። እናንተ ምን ታደርጉ ነበር?'),
  _Tpl('short',
      '[HOOK]\nStop scrolling — ___ in 15 seconds.\n\n[MAIN BODY]\nHere is the one thing: ___\n[PAUSE]\nWhy it works: ___\n\n[OUTRO]\nFollow for part 2.',
      '[HOOK]\nመሸብለልህን አቁም — በ15 ሰከንድ ውስጥ ___።\n\n[MAIN BODY]\nዋናው ነገር ይህ ነው: ___\n[PAUSE]\nለምን እንደሚሰራ: ___\n\n[OUTRO]\nለክፍል 2 ተከተሉን።'),
  _Tpl('review',
      '[HOOK]\nIs ___ really worth your money? I tested it for ___ days.\n\n[MAIN BODY]\nWhat it is: ___\nWhat I loved: ___\nWhat I did not like: ___\n[PAUSE]\nWho should buy it: ___\n\n[OUTRO]\nMy verdict: ___ out of 10.',
      '[HOOK]\n___ በእርግጥ ገንዘባችሁን ይገባዋል? ለ___ ቀናት ሞከርኩት።\n\n[MAIN BODY]\nምንድነው: ___\nየወደድኩት: ___\nያልወደድኩት: ___\n[PAUSE]\nማን መግዛት አለበት: ___\n\n[OUTRO]\nብይኔ: ከ10 ___።'),
  _Tpl('motivation',
      '[HOOK]\nYou do not need more time. You need a reason.\n\n[MAIN BODY]\nWe all start where we are: ___\n[PAUSE]\nSmall steps beat perfect plans: ___\nToday, do just one thing: ___\n\n[OUTRO]\nStart before you are ready.',
      '[HOOK]\nተጨማሪ ጊዜ አያስፈልጋችሁም። ምክንያት ያስፈልጋችኋል።\n\n[MAIN BODY]\nሁላችንም ያለንበት ቦታ ነው የምንጀምረው: ___\n[PAUSE]\nትናንሽ እርምጃዎች ፍጹም እቅዶችን ያሸንፋሉ: ___\nዛሬ አንድ ነገር ብቻ አድርጉ: ___\n\n[OUTRO]\nሳትዘጋጁ ጀምሩ።'),
];

String _kind(String path) {
  final e = pth.extension(path).toLowerCase().replaceFirst('.', '');
  if (['jpg', 'jpeg', 'png', 'gif', 'webp', 'heic', 'bmp'].contains(e)) return 'image';
  if (['mp3', 'm4a', 'wav', 'aac', 'ogg', 'flac', 'opus'].contains(e)) return 'audio';
  return 'file';
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String filter = 'all';

  Future<void> _import() async {
    final app = AppScope.read(context);
    final r = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (r == null) return;
    for (final f in r.files) {
      if (f.path == null) continue;
      final rel = await Store.instance.copyIn(f.path!, 'library');
      await Repo.library.addFile(f.name, rel, await Store.instance.fileSize(rel), _kind(f.path!));
    }
    app.bump();
  }

  Future<void> _noteSheet(LibItem? n) async {
    final app = AppScope.read(context);
    final t = TextEditingController(text: n?.name ?? '');
    final b = TextEditingController(text: n?.body ?? '');
    await showSheet<void>(
      context,
      (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: t, autofocus: n == null, decoration: InputDecoration(labelText: ctx.t('note_title'))),
          const SizedBox(height: 12),
          TextField(controller: b, minLines: 5, maxLines: 12, decoration: InputDecoration(labelText: ctx.t('note_body'))),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () async {
                final title = t.text.trim().isEmpty ? ctx.t('untitled') : t.text.trim();
                if (n == null) {
                  await Repo.library.addNote(title, b.text);
                } else {
                  await Repo.library.updateNote(n.id, title, b.text);
                }
                app.bump();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(ctx.t('save')),
            ),
          ),
        ]),
      ),
    );
  }

  Future<void> _previewTpl(_Tpl t) async {
    final lang = AppScope.read(context).lang;
    final body = lang == 'am' ? t.am : t.en;
    final name = context.t('tpl_${t.key}');
    await showSheet<void>(
      context,
      (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Text(body, style: const TextStyle(height: 1.55)),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                showNewProjectSheet(context, script: body, title: name);
              },
              child: Text(ctx.t('use_template')),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final app = AppScope.of(context);
    final filters = {
      'all': context.t('lib_all'),
      'templates': context.t('lib_templates'),
      'notes': context.t('lib_notes'),
      'image': context.t('lib_images'),
      'audio': context.t('lib_audio'),
    };
    return DbBuilder<List<LibItem>>(
      load: Repo.library.all,
      builder: (context, items) {
        final files = items.where((e) => e.kind != 'note').toList();
        final total = files.fold<int>(0, (a, e) => a + e.size);
        final showTpl = filter == 'all' || filter == 'templates';
        final shown = items.where((e) {
          if (filter == 'all') return true;
          if (filter == 'notes') return e.kind == 'note';
          if (filter == 'templates') return false;
          return e.kind == filter;
        }).toList();
        return ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 28), children: [
          Text(context.t('nav_library'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final e in filters.entries) ...[
                SelChip(e.value, filter == e.key, () => setState(() => filter = e.key)),
                const SizedBox(width: 8),
              ]
            ]),
          ),
          const SizedBox(height: 14),
          AppCard(
            color: kAccent.withAlpha(30),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${files.length} ${context.t('files_word')} · ${fmtBytes(total)}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              Text(context.t('stored_on_device'), style: TextStyle(color: p.muted)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: FilledButton(onPressed: _import, child: Text(context.t('import_files')))),
                const SizedBox(width: 10),
                OutlinedButton(onPressed: () => _noteSheet(null), child: Text(context.t('add_note'))),
              ]),
              const SizedBox(height: 8),
              Text(context.t('lib_independent'), style: TextStyle(color: p.muted, fontSize: 12)),
            ]),
          ),
          if (showTpl) ...[
            const SizedBox(height: 20),
            Text(context.t('templates_h'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            for (final t in _templates) ...[
              AppCard(
                onTap: () => _previewTpl(t),
                child: Row(children: [
                  const Icon(Icons.description_outlined, color: kAccent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(context.t('tpl_${t.key}'), style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(context.t('tpl_${t.key}_d'), style: TextStyle(color: p.muted, fontSize: 13)),
                    ]),
                  ),
                  TextButton(onPressed: () => _previewTpl(t), child: Text(context.t('preview'))),
                ]),
              ),
              const SizedBox(height: 8),
            ],
          ],
          if (filter != 'templates') ...[
            const SizedBox(height: 14),
            if (shown.isEmpty && filter != 'all') Text(context.t('lib_empty'), style: TextStyle(color: p.muted)),
            for (final i in shown) ...[
              AppCard(
                padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
                onTap: i.kind == 'note' ? () => _noteSheet(i) : null,
                child: Row(children: [
                  if (i.kind == 'image' && File(Store.instance.abs(i.path)).existsSync())
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(File(Store.instance.abs(i.path)), width: 48, height: 48, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.image_outlined)),
                    )
                  else
                    Icon(i.kind == 'note' ? Icons.sticky_note_2_outlined : i.kind == 'audio' ? Icons.audiotrack_outlined : Icons.insert_drive_file_outlined,
                        color: kAccent, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(i.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(i.kind == 'note' ? i.body.replaceAll('\n', ' ') : fmtBytes(i.size),
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.muted, fontSize: 12)),
                    ]),
                  ),
                  if (i.kind != 'note')
                    IconButton(
                      tooltip: context.t('share'),
                      icon: const Icon(Icons.ios_share, size: 18),
                      onPressed: () => Share.shareXFiles([XFile(Store.instance.abs(i.path))]),
                    ),
                  IconButton(
                    icon: Icon(Icons.close, size: 18, color: p.muted),
                    onPressed: () async {
                      await Repo.library.delete(i);
                      app.bump();
                      if (context.mounted) toast(context, context.t('removed_toast'));
                    },
                  ),
                ]),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ]);
      },
    );
  }
}
