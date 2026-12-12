import 'package:flutter/material.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../home/quick_create.dart';
import '../project_studio/project_studio_screen.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});
  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  String q = '';
  int stage = -1; // -1 = all
  bool byPublish = false;

  Future<void> _delete(BuildContext context, Project p) async {
    final app = AppScope.read(context);
    final ok = await confirmSheet(context,
        title: context.t('delete_q'),
        body: context.t('delete_body').replaceAll('{title}', p.title),
        keep: context.t('keep_project'),
        danger: context.t('delete_perm'));
    if (!ok) return;
    await Repo.projects.delete(p.id!);
    app.bump();
    if (context.mounted) toast(context, context.t('deleted_toast'));
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        backgroundColor: kAccent,
        foregroundColor: Colors.white,
        onPressed: () => showNewProjectSheet(context),
        child: const Icon(Icons.add),
      ),
      body: DbBuilder<List<Project>>(
        load: Repo.projects.all,
        builder: (context, all) {
          int count(int s) => s < 0 ? all.length : all.where((e) => e.stage == s).length;
          var list = all.where((e) {
            if (stage >= 0 && e.stage != stage) return false;
            final n = q.trim().toLowerCase();
            return n.isEmpty || e.title.toLowerCase().contains(n) || e.summary.toLowerCase().contains(n);
          }).toList();
          if (byPublish) {
            list.sort((a, b) => (a.publishAt ?? 1 << 60).compareTo(b.publishAt ?? 1 << 60));
          }
          return ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 90), children: [
            Row(children: [
              Expanded(child: Text(context.t('nav_projects'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800))),
              PopupMenuButton<bool>(
                color: pal.sheet,
                icon: const Icon(Icons.sort),
                onSelected: (v) => setState(() => byPublish = v),
                itemBuilder: (_) => [
                  CheckedPopupMenuItem(value: false, checked: !byPublish, child: Text(context.t('sort_edited'))),
                  CheckedPopupMenuItem(value: true, checked: byPublish, child: Text(context.t('sort_publish'))),
                ],
              ),
            ]),
            const SizedBox(height: 8),
            TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(hintText: context.t('search_projects'), prefixIcon: const Icon(Icons.search)),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (var s = -1; s < 4; s++) ...[
                  SelChip('${s < 0 ? context.t('all') : context.t('stage_${kStageKeys[s]}')} ${count(s)}', stage == s,
                      () => setState(() => stage = s)),
                  const SizedBox(width: 8),
                ]
              ]),
            ),
            const SizedBox(height: 14),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 60),
                child: Center(child: Text(context.t('no_projects'), style: TextStyle(color: pal.muted))),
              ),
            for (var i = 0; i < list.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Dismissible(
                  key: ValueKey('p${list[i].id}'),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (_) async {
                    await _delete(context, list[i]);
                    return false; // list reloads from DB
                  },
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24),
                    decoration: BoxDecoration(color: kBadBg, borderRadius: BorderRadius.circular(20)),
                    child: const Icon(Icons.delete_outline, color: kBadFg),
                  ),
                  child: _ProjectCard(
                    project: list[i],
                    index: i + 1,
                    onDelete: () => _delete(context, list[i]),
                  ),
                ),
              ),
          ]);
        },
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, required this.index, required this.onDelete});
  final Project project;
  final int index;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final app = AppScope.read(context);
    final pr = project;
    return AppCard(
      onTap: () => openProject(context, pr.id!),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          StageBadge(pr.stage),
          const SizedBox(width: 10),
          Text(index.toString().padLeft(2, '0'), style: TextStyle(color: p.muted, fontWeight: FontWeight.w700)),
          const Spacer(),
          SizedBox(
            height: 28,
            child: PopupMenuButton<String>(
              color: p.sheet,
              padding: EdgeInsets.zero,
              icon: Icon(Icons.more_horiz, color: p.muted),
              onSelected: (v) async {
                if (v == 'open') {
                  openProject(context, pr.id!);
                } else if (v == 'dup') {
                  await Repo.projects.duplicate(pr.id!, context.t('copy_suffix'));
                  app.bump();
                } else {
                  onDelete();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'open', child: Text(context.t('open'))),
                PopupMenuItem(value: 'dup', child: Text(context.t('duplicate'))),
                PopupMenuItem(value: 'del', child: Text(context.t('delete'), style: const TextStyle(color: kBadFg))),
              ],
            ),
          ),
        ]),
        const SizedBox(height: 8),
        Text(pr.title.isEmpty ? context.t('untitled') : pr.title,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        if (pr.summary.isNotEmpty)
          Text(pr.summary, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.muted)),
        const SizedBox(height: 10),
        Text('${pr.platformList.isEmpty ? '—' : pr.platformList.join(' · ')} • ${pr.targetMin} ${context.t('min')}',
            style: TextStyle(color: p.muted, fontSize: 13)),
      ]),
    );
  }
}
