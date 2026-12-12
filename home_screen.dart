import 'package:flutter/material.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../profile/profile_screen.dart';
import '../project_studio/project_studio_screen.dart';
import '../settings/guide_screen.dart';
import 'quick_create.dart';

class _HomeData {
  _HomeData(this.projects, this.ideas);
  final List<Project> projects;
  final List<Idea> ideas;
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<_HomeData> _load() async => _HomeData(await Repo.projects.all(), await Repo.ideas.all());

  int _day(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;
  }

  int _streak(_HomeData d) {
    final days = <int>{
      ...d.projects.map((e) => _day(e.updatedAt)),
      ...d.ideas.map((e) => _day(e.createdAt)),
    };
    var cur = _day(DateTime.now().millisecondsSinceEpoch);
    if (!days.contains(cur)) cur--;
    var n = 0;
    while (days.contains(cur)) {
      n++;
      cur--;
    }
    return n;
  }

  @override
  Widget build(BuildContext context) {
    return DbBuilder<_HomeData>(load: _load, builder: _body);
  }

  Widget _body(BuildContext context, _HomeData d) {
    final app = AppScope.of(context);
    final p = context.pal;
    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    final doneWeek = d.projects
        .where((e) => e.published && (e.publishedAt ?? 0) >= weekStart.millisecondsSinceEpoch)
        .length;
    final goal = app.weeklyGoal;
    final active = d.projects.where((e) => !e.published).toList();
    final lastEdited = active.isEmpty ? null : active.first; // list is ordered by updated_at DESC
    final ready = d.projects.where((e) => e.stage == 2).length;
    final startToday = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    final upcoming = active.where((e) => e.publishAt != null && e.publishAt! >= startToday).toList()
      ..sort((a, b) => a.publishAt!.compareTo(b.publishAt!));

    return ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 28), children: [
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Eyebrow(context.t('eyebrow')),
            Text(app.name.isEmpty ? 'CreatorFlow' : '${context.t('welcome')}, ${app.name}',
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          ]),
        ),
        InkWell(
          customBorder: const CircleBorder(),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
          child: const AvatarBadge(radius: 22),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<String>(
          color: p.sheet,
          onSelected: (v) => v == 'idea' ? showIdeaSheet(context) : showNewProjectSheet(context),
          itemBuilder: (_) => [
            PopupMenuItem(value: 'idea', child: Text(context.t('new_idea'))),
            PopupMenuItem(value: 'project', child: Text(context.t('new_project'))),
          ],
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(color: kAccent, shape: BoxShape.circle),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        ),
      ]),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Pill.ok('✓ ${context.t('all_saved')}'),
        Pill(context.t('on_device')),
        TextButton.icon(
          style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GuideScreen())),
          icon: const Icon(Icons.menu_book_outlined, size: 18),
          label: Text(context.t('guide')),
        ),
      ]),
      const SizedBox(height: 16),
      Text(context.t('hero'), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
      Text(fmtDate(context, now, 'EEEE, MMMM d'), style: TextStyle(color: p.muted)),
      const SizedBox(height: 14),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Eyebrow(context.t('weekly_goal'))),
            Text('$doneWeek / $goal', style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
                value: goal == 0 ? 0 : (doneWeek / goal).clamp(0.0, 1.0),
                minHeight: 8, color: kAccent, backgroundColor: p.border),
          ),
          const SizedBox(height: 10),
          Text('🔥 ${_streak(d)} ${context.t('streak')} · $doneWeek ${context.t('published_week')}',
              style: TextStyle(color: p.muted, fontSize: 13)),
        ]),
      ),
      const SizedBox(height: 22),
      Row(children: [
        Expanded(child: Text(context.t('quick_ideas'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
        TextButton(onPressed: () => showIdeaSheet(context), child: Text('+ ${context.t('add')}')),
      ]),
      AppCard(
        onTap: () => showIdeaSheet(context),
        child: Row(children: [
          const Icon(Icons.bolt, color: kAccent),
          const SizedBox(width: 12),
          Expanded(child: Text(context.t('capture_hint'), style: TextStyle(color: p.muted))),
        ]),
      ),
      for (final i in d.ideas.take(3)) ...[
        const SizedBox(height: 10),
        AppCard(
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(i.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                if (i.note.isNotEmpty && i.note != i.title)
                  Text(i.note, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.muted, fontSize: 13)),
                if (i.platform.isNotEmpty) ...[const SizedBox(height: 6), Pill(i.platform)],
              ]),
            ),
            TextButton(
              onPressed: () async {
                final id = await Repo.ideas.toProject(i, app.defaultChecklist());
                app.bump();
                if (context.mounted) {
                  toast(context, context.t('idea_converted'));
                  await openProject(context, id);
                }
              },
              child: Text(context.t('to_project')),
            ),
            IconButton(
              icon: Icon(Icons.close, size: 18, color: p.muted),
              onPressed: () async {
                await Repo.ideas.delete(i.id!);
                app.bump();
              },
            ),
          ]),
        ),
      ],
      const SizedBox(height: 22),
      Text(context.t('pick_up'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      if (lastEdited == null)
        AppCard(
          onTap: () => showNewProjectSheet(context),
          child: Row(children: [
            const Icon(Icons.movie_creation_outlined, color: kAccent),
            const SizedBox(width: 12),
            Expanded(child: Text(context.t('start_first'), style: const TextStyle(fontWeight: FontWeight.w700))),
          ]),
        )
      else
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              StageBadge(lastEdited.stage),
              const Spacer(),
              Text('${context.t('edited')} ${ago(context, lastEdited.updatedAt)}', style: TextStyle(color: p.muted, fontSize: 12)),
            ]),
            const SizedBox(height: 10),
            Text(lastEdited.title.isEmpty ? context.t('untitled') : lastEdited.title,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (lastEdited.words / (lastEdited.targetMin * app.wpm)).clamp(0.0, 1.0),
                minHeight: 6, color: kAccent, backgroundColor: p.border,
              ),
            ),
            const SizedBox(height: 6),
            Text('${lastEdited.words} ${context.t('words')} · ${context.t('script')}', style: TextStyle(color: p.muted, fontSize: 12)),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                  onPressed: () => openProject(context, lastEdited.id!, tab: 1), child: Text(context.t('continue_writing'))),
            ),
          ]),
        ),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: _Kpi(label: context.t('active'), value: active.length)),
        const SizedBox(width: 12),
        Expanded(child: _Kpi(label: context.t('ready_film'), value: ready)),
      ]),
      const SizedBox(height: 22),
      Row(children: [
        Expanded(child: Text(context.t('horizon'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
        TextButton(onPressed: () => app.goTab(2), child: Text(context.t('view_calendar'))),
      ]),
      if (upcoming.isEmpty)
        Text(context.t('nothing_scheduled'), style: TextStyle(color: p.muted))
      else
        for (final e in upcoming.take(3)) ...[
          AppCard(
            onTap: () => openProject(context, e.id!),
            child: Row(children: [
              Container(
                width: 56,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(color: kAccent.withAlpha(40), borderRadius: BorderRadius.circular(14)),
                child: Text(fmtDate(context, DateTime.fromMillisecondsSinceEpoch(e.publishAt!), 'MMM\nd').toUpperCase(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFB98AFF), fontWeight: FontWeight.w800, fontSize: 13, height: 1.2)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.title.isEmpty ? context.t('untitled') : e.title,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('${context.t('publish_to')} ${e.platformList.isEmpty ? '—' : e.platformList.join(', ')}',
                      style: TextStyle(color: p.muted, fontSize: 13)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 10),
        ],
    ]);
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value});
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value.toString().padLeft(2, '0'), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800)),
          Text(label, style: TextStyle(color: context.pal.muted)),
        ]),
      );
}
