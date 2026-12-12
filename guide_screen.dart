import 'package:flutter/material.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/widgets.dart';

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});
  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  String? lang; // local override so the guide can be read in either language

  @override
  Widget build(BuildContext context) {
    final l = lang ?? AppScope.of(context).lang;
    final p = context.pal;
    String g(String k) => S.get(l, k);
    return Scaffold(
      appBar: AppBar(title: Text(g('how_to_use'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
        SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'en', label: Text('English')), ButtonSegment(value: 'am', label: Text('አማርኛ'))],
          selected: {l},
          onSelectionChanged: (s) => setState(() => lang = s.first),
        ),
        const SizedBox(height: 14),
        Text(g('g_intro'), style: TextStyle(color: p.muted)),
        const SizedBox(height: 14),
        for (var i = 1; i <= 8; i++) ...[
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CircleAvatar(radius: 14, backgroundColor: kAccent, child: Text('$i', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
                const SizedBox(width: 12),
                Expanded(child: Text(g('g_${i}t'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
              ]),
              const SizedBox(height: 10),
              Text(g('g_$i'), style: const TextStyle(fontSize: 15, height: 1.6)),
            ]),
          ),
          const SizedBox(height: 12),
        ],
      ]),
    );
  }
}
