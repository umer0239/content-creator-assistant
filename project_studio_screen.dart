import 'package:flutter/material.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import 'media_tab.dart';
import 'overview_tab.dart';
import 'publish_tab.dart';
import 'script_tab.dart';
import 'studio_ctl.dart';

Future<void> openProject(BuildContext context, int id, {int tab = 0}) async {
  final app = AppScope.read(context);
  await Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => ProjectStudioScreen(id: id, initialTab: tab)));
  app.bump();
}

class ProjectStudioScreen extends StatefulWidget {
  const ProjectStudioScreen({super.key, required this.id, this.initialTab = 0});
  final int id, initialTab;
  @override
  State<ProjectStudioScreen> createState() => _ProjectStudioScreenState();
}

class _ProjectStudioScreenState extends State<ProjectStudioScreen> with SingleTickerProviderStateMixin {
  late final TabController tc = TabController(length: 4, vsync: this, initialIndex: widget.initialTab);
  final deb = Debouncer();
  Project? p;
  late StudioCtl ctl;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final x = await Repo.projects.get(widget.id);
    if (!mounted) return;
    if (x == null) {
      Navigator.pop(context);
      return;
    }
    ctl = StudioCtl(p: x, changed: _changed, refresh: () => setState(() {}), goTab: (i) => tc.animateTo(i), pickDate: _pickDate);
    setState(() => p = x);
  }

  @override
  void dispose() {
    deb.dispose(); // flushes pending autosave
    tc.dispose();
    super.dispose();
  }

  void _changed({bool notifs = false}) {
    final pr = p!;
    deb.run(() => Repo.projects.update(pr, notifs: notifs));
  }

  Future<void> _setStage(int s) async {
    final pr = p!;
    pr.stage = s;
    pr.publishedAt = s >= 3 ? DateTime.now().millisecondsSinceEpoch : null;
    await Repo.projects.update(pr, notifs: true);
    if (mounted) setState(() {});
  }

  Future<void> _pickDate() async {
    final pr = p!;
    final now = DateTime.now();
    final cur = pr.publishAt == null ? now : DateTime.fromMillisecondsSinceEpoch(pr.publishAt!);
    final d = await showDatePicker(
        context: context,
        initialDate: cur,
        firstDate: DateTime(now.year - 1),
        lastDate: DateTime(now.year + 5));
    if (d == null || !mounted) return;
    final tm = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(cur));
    if (tm == null || !mounted) return;
    pr.publishAt = DateTime(d.year, d.month, d.day, tm.hour, tm.minute).millisecondsSinceEpoch;
    await Repo.projects.update(pr, notifs: true);
    if (mounted) setState(() {});
  }

  Future<void> _menu(String v) async {
    final pr = p!;
    final app = AppScope.read(context);
    if (v.startsWith('stage')) {
      await _setStage(int.parse(v.substring(5)));
    } else if (v == 'dup') {
      await Repo.projects.duplicate(pr.id!, context.t('copy_suffix'));
      app.bump();
      if (mounted) toast(context, context.t('duplicated'));
    } else if (v == 'del') {
      final ok = await confirmSheet(context,
          title: context.t('delete_q'),
          body: context.t('delete_body').replaceAll('{title}', pr.title),
          keep: context.t('keep_project'),
          danger: context.t('delete_perm'));
      if (!ok || !mounted) return;
      final m = ScaffoldMessenger.of(context);
      final msg = context.t('deleted_toast');
      final nav = Navigator.of(context);
      deb.dispose();
      await Repo.projects.delete(pr.id!);
      app.bump();
      nav.pop();
      m.showSnackBar(snack(msg));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final pr = p;
    if (pr == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Row(children: [
              IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(pr.title.isEmpty ? context.t('untitled') : pr.title,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  Text('${pr.platformList.isEmpty ? '—' : pr.platformList.join(' · ')} • ${pr.targetMin} ${context.t('min')}',
                      style: TextStyle(color: pal.muted, fontSize: 12)),
                ]),
              ),
              PopupMenuButton<String>(
                color: pal.sheet,
                onSelected: _menu,
                itemBuilder: (_) => [
                  for (var i = 0; i < 4; i++)
                    CheckedPopupMenuItem(value: 'stage$i', checked: pr.stage == i, child: Text(context.t('stage_${kStageKeys[i]}'))),
                  const PopupMenuDivider(),
                  PopupMenuItem(value: 'dup', child: Text(context.t('duplicate'))),
                  PopupMenuItem(value: 'del', child: Text(context.t('delete'), style: const TextStyle(color: kBadFg))),
                ],
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Row(children: [
              for (var i = 0; i < 4; i++)
                Expanded(
                  child: GestureDetector(
                    onTap: () => _setStage(i),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(children: [
                        Container(
                          height: 5,
                          decoration: BoxDecoration(
                              color: i <= pr.stage ? kAccent : pal.border, borderRadius: BorderRadius.circular(9)),
                        ),
                        const SizedBox(height: 4),
                        Text(context.t('stage_${kStageKeys[i]}'),
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: i == pr.stage ? FontWeight.w800 : FontWeight.w500,
                                color: i == pr.stage ? pal.text : pal.muted)),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
          TabBar(
            controller: tc,
            indicatorColor: kAccent,
            labelColor: pal.text,
            unselectedLabelColor: pal.muted,
            dividerColor: pal.border,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            tabs: [
              Tab(text: context.t('tab_overview')),
              Tab(text: context.t('tab_script')),
              Tab(text: context.t('tab_media')),
              Tab(text: context.t('tab_publish')),
            ],
          ),
          Expanded(
            child: TabBarView(controller: tc, children: [
              OverviewTab(ctl: ctl),
              ScriptTab(ctl: ctl),
              MediaTab(ctl: ctl),
              PublishTab(ctl: ctl, setStage: _setStage),
            ]),
          ),
        ]),
      ),
    );
  }
}
