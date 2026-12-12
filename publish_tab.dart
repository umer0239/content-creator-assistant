import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import 'studio_ctl.dart';

class PublishTab extends StatefulWidget {
  const PublishTab({super.key, required this.ctl, required this.setStage});
  final StudioCtl ctl;
  final Future<void> Function(int) setStage;
  @override
  State<PublishTab> createState() => _PublishTabState();
}

class _PublishTabState extends State<PublishTab> with AutomaticKeepAliveClientMixin {
  Project get p => widget.ctl.p;
  final desc = TextEditingController();
  final deb = Debouncer();
  String current = 'general';
  bool copied = false;
  List<LinkItem> links = [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    current = p.platformList.isEmpty ? 'general' : p.platformList.first;
    _loadDesc();
    _loadLinks();
  }

  @override
  void dispose() {
    deb.dispose();
    desc.dispose();
    super.dispose();
  }

  String get _key {
    final l = p.platformList;
    if (l.isEmpty) return 'general';
    return l.contains(current) ? current : l.first;
  }

  Future<void> _loadDesc() async {
    final t = await Repo.descriptions.get(p.id!, _key);
    if (mounted) setState(() => desc.text = t);
  }

  Future<void> _loadLinks() async {
    final l = await Repo.links.list(p.id!);
    if (mounted) setState(() => links = l);
  }

  void _saveDesc() {
    final k = _key;
    final id = p.id!;
    final t = desc.text;
    deb.run(() => Repo.descriptions.set(id, k, t));
  }

  Future<void> _switch(String n) async {
    deb.dispose(); // flush current text for the old platform
    current = n;
    await _loadDesc();
  }

  Future<void> _addLink() async {
    final t = TextEditingController();
    final u = TextEditingController();
    final ok = await showSheet<bool>(
      context,
      (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: t, autofocus: true, decoration: InputDecoration(labelText: ctx.t('link_title'))),
          const SizedBox(height: 12),
          TextField(controller: u, keyboardType: TextInputType.url, decoration: InputDecoration(labelText: ctx.t('link_url'))),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('save')))),
        ]),
      ),
    );
    if (ok != true || u.text.trim().isEmpty) return;
    var url = u.text.trim();
    if (!url.contains('://')) url = 'https://$url';
    await Repo.links.add(p.id!, t.text.trim().isEmpty ? url : t.text.trim(), url);
    _loadLinks();
  }

  Future<void> _open(String url) async {
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && mounted) toast(context, context.t('link_fail'));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final app = AppScope.of(context);
    final pal = context.pal;
    final key = _key;
    final limit = kCharLimits[key];
    final len = desc.text.characters.length;
    final over = limit != null && len > limit;
    final dateTxt = p.publishAt == null
        ? context.t('not_set')
        : fmtDate(context, DateTime.fromMillisecondsSinceEpoch(p.publishAt!), 'EEE, MMM d · h:mm a');

    return ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 40), children: [
      AppCard(
        onTap: widget.ctl.pickDate,
        child: Row(children: [
          const Icon(Icons.event_outlined, color: kAccent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Eyebrow(context.t('publish_date')),
              Text(dateTxt, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ]),
          ),
          p.published ? Pill.ok(context.t('published').toUpperCase()) : Pill(context.t('planned').toUpperCase(), bg: kAccent.withAlpha(45), fg: const Color(0xFFB98AFF)),
        ]),
      ),
      const SizedBox(height: 16),
      Eyebrow(context.t('platform')),
      const SizedBox(height: 8),
      PlatformPicker(
        selected: p.platformList,
        onChanged: (l) async {
          setState(() => p.platformList = l);
          widget.ctl.changed();
          widget.ctl.refresh();
          await _switch(l.isEmpty ? 'general' : (l.contains(current) ? current : l.first));
        },
      ),
      if (p.platformList.length > 1) ...[
        const SizedBox(height: 14),
        Eyebrow(context.t('descr_for')),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final n in p.platformList) SelChip(n, n == key, () => _switch(n)),
        ]),
      ],
      const SizedBox(height: 18),
      Text(context.t('descr'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      TextField(
        controller: desc,
        minLines: 6,
        maxLines: 14,
        onChanged: (_) {
          _saveDesc();
          setState(() {});
        },
      ),
      const SizedBox(height: 6),
      Row(children: [
        Text(limit == null ? '$len' : '$len / $limit',
            style: TextStyle(color: over ? kBadFg : pal.muted, fontSize: 12, fontWeight: FontWeight.w600)),
        const Spacer(),
        TextButton(
          onPressed: () {
            final add = [app.footer.trim(), app.tags.trim()].where((e) => e.isNotEmpty).join('\n\n');
            if (add.isEmpty) {
              toast(context, context.t('no_brand'));
              return;
            }
            if (desc.text.contains(add)) return;
            desc.text = desc.text.isEmpty ? add : '${desc.text.trimRight()}\n\n$add';
            desc.selection = TextSelection.collapsed(offset: desc.text.length);
            _saveDesc();
            setState(() {});
          },
          child: Text(context.t('insert_brand')),
        ),
      ]),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: desc.text));
            setState(() => copied = true);
            Timer(const Duration(seconds: 2), () {
              if (mounted) setState(() => copied = false);
            });
          },
          icon: Icon(copied ? Icons.check : Icons.copy, size: 18, color: copied ? kOkFg : null),
          label: Text(copied ? context.t('copied') : context.t('copy')),
        ),
      ),
      const SizedBox(height: 24),
      Row(children: [
        Expanded(child: Text(context.t('links_vault'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
        TextButton(onPressed: _addLink, child: Text('+ ${context.t('add')}')),
      ]),
      if (links.isEmpty) Text(context.t('no_links'), style: TextStyle(color: pal.muted)),
      for (final l in links) ...[
        AppCard(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(l.url, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: pal.muted, fontSize: 12)),
              ]),
            ),
            IconButton(
              tooltip: context.t('copy'),
              icon: const Icon(Icons.copy, size: 18),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: l.url));
                if (context.mounted) toast(context, context.t('copied'));
              },
            ),
            IconButton(tooltip: context.t('open_link'), icon: const Icon(Icons.open_in_new, size: 18), onPressed: () => _open(l.url)),
            IconButton(
              icon: Icon(Icons.close, size: 18, color: pal.muted),
              onPressed: () async {
                await Repo.links.delete(l.id);
                _loadLinks();
              },
            ),
          ]),
        ),
        const SizedBox(height: 8),
      ],
      const SizedBox(height: 20),
      SizedBox(
        width: double.infinity,
        child: p.published
            ? OutlinedButton(
                onPressed: () async {
                  await widget.setStage(2);
                  widget.ctl.refresh();
                },
                child: Text(context.t('back_to_studio')))
            : FilledButton(
                onPressed: () async {
                  await widget.setStage(3);
                  widget.ctl.refresh();
                  if (context.mounted) toast(context, context.t('marked_toast'));
                },
                child: Text(context.t('mark_published'))),
      ),
    ]);
  }
}
