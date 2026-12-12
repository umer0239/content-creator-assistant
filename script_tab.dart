import 'package:flutter/material.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../teleprompter/teleprompter_screen.dart';
import 'studio_ctl.dart';

class ScriptTab extends StatefulWidget {
  const ScriptTab({super.key, required this.ctl});
  final StudioCtl ctl;
  @override
  State<ScriptTab> createState() => _ScriptTabState();
}

class _ScriptTabState extends State<ScriptTab> with AutomaticKeepAliveClientMixin {
  Project get p => widget.ctl.p;
  late final c = TextEditingController(text: p.script);

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  void _insert(String s) {
    final text = c.text;
    final sel = c.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    c.value = TextEditingValue(
      text: text.replaceRange(start, end, s),
      selection: TextSelection.collapsed(offset: start + s.length),
    );
    p.script = c.text;
    widget.ctl.changed();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final app = AppScope.of(context);
    final pal = context.pal;
    final words = wordCount(c.text);
    final mins = words == 0 ? 0 : (words / app.wpm).ceil();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Pill.ok(context.t('saved_locally')),
          Text('$words ${context.t('words')} · ~$mins ${context.t('min')}',
              style: TextStyle(color: pal.muted, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                fullscreenDialog: true, builder: (_) => TeleprompterScreen(title: p.title, script: c.text, wpm: app.wpm))),
            child: Text(context.t('open_tp')),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final e in {
              '+ Hook': '\n[HOOK]\n',
              '+ Main Body': '\n[MAIN BODY]\n',
              '+ Outro': '\n[OUTRO]\n',
              '+ [PAUSE]': ' [PAUSE] ',
            }.entries) ...[
              ActionChip(label: Text(e.key), onPressed: () => _insert(e.value)),
              const SizedBox(width: 8),
            ]
          ]),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: TextField(
            controller: c,
            expands: true,
            maxLines: null,
            minLines: null,
            textAlignVertical: TextAlignVertical.top,
            style: const TextStyle(fontSize: 17, height: 1.55),
            decoration: InputDecoration(hintText: context.t('script_hint')),
            onChanged: (v) {
              p.script = v;
              widget.ctl.changed();
              setState(() {});
            },
          ),
        ),
      ]),
    );
  }
}
