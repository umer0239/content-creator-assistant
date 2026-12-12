import 'package:flutter/material.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../project_studio/project_studio_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? selected;

  bool _same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return DbBuilder<List<Project>>(
      load: Repo.projects.all,
      builder: (context, all) {
        final sched = all.where((e) => e.publishAt != null).toList();
        DateTime dt(Project e) => DateTime.fromMillisecondsSinceEpoch(e.publishAt!);
        bool hasOn(DateTime d) => sched.any((e) => _same(dt(e), d));
        final today = DateTime.now();
        final startToday = DateTime(today.year, today.month, today.day);
        final lead = DateTime(month.year, month.month, 1).weekday % 7; // Sunday first
        final days = DateUtils.getDaysInMonth(month.year, month.month);

        final list = (selected != null
                ? sched.where((e) => _same(dt(e), selected!))
                : sched.where((e) => !e.published && !dt(e).isBefore(startToday)))
            .toList()
          ..sort((a, b) => a.publishAt!.compareTo(b.publishAt!));

        return ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 28), children: [
          Text(context.t('nav_calendar'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          AppCard(
            child: Column(children: [
              Row(children: [
                IconButton(
                    onPressed: () => setState(() => month = DateTime(month.year, month.month - 1)),
                    icon: const Icon(Icons.chevron_left)),
                Expanded(
                    child: Text(fmtDate(context, month, 'MMMM yyyy'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                IconButton(
                    onPressed: () => setState(() => month = DateTime(month.year, month.month + 1)),
                    icon: const Icon(Icons.chevron_right)),
              ]),
              Row(children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Center(
                      child: Text(fmtDate(context, DateTime(2023, 1, 1 + i), 'E'),
                          style: TextStyle(color: p.muted, fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ),
              ]),
              const SizedBox(height: 6),
              GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (var i = 0; i < lead; i++) const SizedBox(),
                  for (var d = 1; d <= days; d++)
                    Builder(builder: (_) {
                      final date = DateTime(month.year, month.month, d);
                      final isToday = _same(date, today);
                      final isSel = selected != null && _same(date, selected!);
                      return InkWell(
                        borderRadius: BorderRadius.circular(99),
                        onTap: () => setState(() => selected = isSel ? null : date),
                        child: Container(
                          margin: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isToday ? kAccent : null,
                            border: isSel ? Border.all(color: kAccent, width: 2) : null,
                          ),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Text('$d',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: isToday ? Colors.white : p.text)),
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.only(top: 2),
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: hasOn(date) ? (isToday ? Colors.white : kAccent) : Colors.transparent),
                            ),
                          ]),
                        ),
                      );
                    }),
                ],
              ),
            ]),
          ),
          const SizedBox(height: 20),
          Text(selected == null ? context.t('coming_up') : fmtDate(context, selected!, 'EEEE, MMM d'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (list.isEmpty)
            Text(context.t(selected == null ? 'nothing_scheduled' : 'nothing_day'), style: TextStyle(color: p.muted)),
          for (final e in list) ...[
            AppCard(
              onTap: () => openProject(context, e.id!),
              child: Row(children: [
                Container(
                  width: 52,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(color: kAccent.withAlpha(40), borderRadius: BorderRadius.circular(14)),
                  child: Text(fmtDate(context, dt(e), 'MMM\nd').toUpperCase(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFB98AFF), fontWeight: FontWeight.w800, fontSize: 12, height: 1.2)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(e.title.isEmpty ? context.t('untitled') : e.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${fmtDate(context, dt(e), 'h:mm a')} · ${e.platformList.isEmpty ? '—' : e.platformList.join(', ')}',
                        style: TextStyle(color: p.muted, fontSize: 13)),
                  ]),
                ),
                if (e.published) Pill.ok('✓'),
              ]),
            ),
            const SizedBox(height: 10),
          ],
        ]);
      },
    );
  }
}
