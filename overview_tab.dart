import 'package:flutter/material.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import 'studio_ctl.dart';

class OverviewTab extends StatefulWidget {
  const OverviewTab({super.key, required this.ctl});
  final StudioCtl ctl;
  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab> with AutomaticKeepAliveClientMixin {
  Project get p => widget.ctl.p;
  late final title = TextEditingController(text: p.title);
  late final summary = TextEditingController(text: p.summary);
  late final idea = TextEditingController(text: p.coreIdea);
  late final niche = TextEditingController(text: p.niche);
  final addC = TextEditingController();
  List<CheckItem> items = [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await Repo.checklist.list(p.id!);
    if (mounted) setState(() => items = l);
  }

  @override
  void dispose() {
    for (final c in [title, summary, idea, niche, addC]) {
      c.dispose();
    }
    super.dispose();
  }

  void _edit() {
    widget.ctl.changed();
    widget.ctl.refresh();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final pal = context.pal;
    final done = items.where((e) => e.done).length;
    final dateTxt = p.publishAt == null
        ? context.t('not_set')
        : fmtDate(context, DateTime.fromMillisecondsSinceEpoch(p.publishAt!), 'MMM d · h:mm a');
    return ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 40), children: [
      Pill.ok(context.t('saved_locally')),
      const SizedBox(height: 12),
      TextField(
        controller: title,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        decoration: InputDecoration(labelText: context.t('headline')),
        onChanged: (v) {
          p.title = v;
          _edit();
        },
      ),
      const SizedBox(height: 12),
      TextField(
        controller: summary,
        minLines: 1,
        maxLines: 3,
        decoration: InputDecoration(labelText: context.t('summary')),
        onChanged: (v) {
          p.summary = v;
          widget.ctl.changed();
        },
      ),
      const SizedBox(height: 16),
      Eyebrow(context.t('platform')),
      const SizedBox(height: 8),
      PlatformPicker(
          selected: p.platformList,
          onChanged: (l) {
            setState(() => p.platformList = l);
            _edit();
          }),
      const SizedBox(height: 14),
      TextField(
        controller: niche,
        decoration: InputDecoration(labelText: context.t('niche_tag'), hintText: context.t('niche_hint')),
        onChanged: (v) {
          p.niche = v;
          widget.ctl.changed();
        },
      ),
      const SizedBox(height: 16),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.t('core_idea'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          TextField(
            controller: idea,
            minLines: 3,
            maxLines: 8,
            decoration: InputDecoration(hintText: context.t('core_idea_hint')),
            onChanged: (v) {
              p.coreIdea = v;
              widget.ctl.changed();
            },
          ),
        ]),
      ),
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: AppCard(
            onTap: widget.ctl.pickDate,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Eyebrow(context.t('publish_date')),
              const SizedBox(height: 8),
              Text(dateTxt, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 4),
              Icon(Icons.edit_calendar_outlined, size: 18, color: pal.muted),
            ]),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: const EdgeInsets.only(left: 8), child: Eyebrow(context.t('target_length'))),
              const SizedBox(height: 4),
              Stepper2(
                  value: p.targetMin,
                  min: 1,
                  max: 240,
                  suffix: ' ${context.t('min')}',
                  onChanged: (v) {
                    setState(() => p.targetMin = v);
                    _edit();
                  }),
            ]),
          ),
        ),
      ]),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: Text(context.t('checklist'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
        Pill('$done / ${items.length}'),
      ]),
      const SizedBox(height: 8),
      for (final it in items)
        Row(children: [
          Checkbox(
            value: it.done,
            onChanged: (v) async {
              setState(() => it.done = v ?? false);
              await Repo.checklist.setDone(it.id, it.done);
            },
          ),
          Expanded(
            child: Text(it.text,
                style: TextStyle(
                    decoration: it.done ? TextDecoration.lineThrough : null,
                    color: it.done ? pal.muted : pal.text)),
          ),
          IconButton(
            icon: Icon(Icons.close, size: 18, color: pal.muted),
            onPressed: () async {
              await Repo.checklist.delete(it.id);
              _load();
            },
          ),
        ]),
      Row(children: [
        Expanded(
          child: TextField(
            controller: addC,
            decoration: InputDecoration(hintText: context.t('add_item')),
            onSubmitted: (_) => _addItem(),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          style: IconButton.styleFrom(backgroundColor: kAccent),
          onPressed: _addItem,
          icon: const Icon(Icons.add),
        ),
      ]),
      const SizedBox(height: 20),
      AppCard(
        color: kAccent.withAlpha(30),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Eyebrow(context.t('next_step')),
          const SizedBox(height: 6),
          Text(context.t('next_step_body')),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => widget.ctl.goTab(1), child: Text(context.t('open_script'))),
        ]),
      ),
    ]);
  }

  Future<void> _addItem() async {
    final t = addC.text.trim();
    if (t.isEmpty) return;
    await Repo.checklist.add(p.id!, t);
    addC.clear();
    _load();
  }
}
