import 'package:flutter/material.dart';
import '../../core/app_state.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../project_studio/project_studio_screen.dart';

Future<void> showIdeaSheet(BuildContext context) async {
  final app = AppScope.read(context);
  final title = TextEditingController();
  final note = TextEditingController();
  var platform = '';
  await showSheet<void>(context, (ctx) {
    return StatefulBuilder(builder: (ctx, setS) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ctx.t('new_idea'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          TextField(controller: title, autofocus: true, decoration: InputDecoration(labelText: ctx.t('idea_title'))),
          const SizedBox(height: 12),
          TextField(controller: note, minLines: 3, maxLines: 6, decoration: InputDecoration(labelText: ctx.t('idea_note'))),
          const SizedBox(height: 14),
          Eyebrow(ctx.t('platform_tag')),
          const SizedBox(height: 8),
          PlatformPicker(single: true, selected: platform.isEmpty ? [] : [platform], onChanged: (l) => setS(() => platform = l.isEmpty ? '' : l.first)),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () async {
                final t = title.text.trim();
                final n = note.text.trim();
                if (t.isEmpty && n.isEmpty) return;
                await Repo.ideas.add(t.isEmpty ? n.split('\n').first : t, n, platform);
                app.bump();
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) toast(context, context.t('idea_saved'));
              },
              child: Text(ctx.t('save')),
            ),
          ),
        ]),
      );
    });
  });
}

Future<void> showNewProjectSheet(BuildContext context, {String? script, String? title}) async {
  final app = AppScope.read(context);
  final c = TextEditingController(text: title ?? '');
  var platforms = <String>['YouTube'];
  await showSheet<void>(context, (ctx) {
    return StatefulBuilder(builder: (ctx, setS) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ctx.t('new_project'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          TextField(controller: c, autofocus: true, decoration: InputDecoration(labelText: ctx.t('project_title'))),
          const SizedBox(height: 14),
          Eyebrow(ctx.t('platform')),
          const SizedBox(height: 8),
          PlatformPicker(selected: platforms, onChanged: (l) => setS(() => platforms = l)),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () async {
                final t = c.text.trim();
                if (t.isEmpty) return;
                final p = Project(title: t, script: script ?? '');
                p.platformList = platforms;
                if (script != null) p.stage = 1;
                final id = await Repo.projects.create(p, checklist: app.defaultChecklist());
                app.bump();
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) await openProject(context, id);
              },
              child: Text(ctx.t('create')),
            ),
          ),
        ]),
      );
    });
  });
}
