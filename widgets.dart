import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/local_storage_service.dart';
import 'app_state.dart';
import 'app_theme.dart';
import 'constants.dart';

class Debouncer {
  Timer? _t;
  VoidCallback? _pending;
  void run(VoidCallback f, [int ms = 350]) {
    _t?.cancel();
    _pending = f;
    _t = Timer(Duration(milliseconds: ms), () {
      final p = _pending;
      _pending = null;
      p?.call();
    });
  }

  /// Runs any pending write immediately (call from dispose so nothing is lost).
  void dispose() {
    _t?.cancel();
    final p = _pending;
    _pending = null;
    p?.call();
  }
}

/// Reloads [load] whenever AppState.rev changes; keeps last data on screen (no flicker).
class DbBuilder<T> extends StatefulWidget {
  const DbBuilder({super.key, required this.load, required this.builder});
  final Future<T> Function() load;
  final Widget Function(BuildContext, T) builder;
  @override
  State<DbBuilder<T>> createState() => _DbBuilderState<T>();
}

class _DbBuilderState<T> extends State<DbBuilder<T>> {
  T? data;
  bool loaded = false;
  int _rev = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final r = AppScope.of(context).rev;
    if (r != _rev) {
      _rev = r;
      _reload();
    }
  }

  Future<void> _reload() async {
    final d = await widget.load();
    if (!mounted) return;
    setState(() {
      data = d;
      loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!loaded) return const Center(child: CircularProgressIndicator());
    return widget.builder(context, data as T);
  }
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Material(
      color: color ?? p.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20), side: BorderSide(color: p.border)),
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.bg, this.fg});
  const Pill.ok(this.text, {super.key})
      : bg = kOkBg,
        fg = kOkFg;
  const Pill.bad(this.text, {super.key})
      : bg = kBadBg,
        fg = kBadFg;
  final String text;
  final Color? bg, fg;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg ?? p.border, borderRadius: BorderRadius.circular(99)),
      child: Text(text,
          style: TextStyle(color: fg ?? p.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .4)),
    );
  }
}

class StageBadge extends StatelessWidget {
  const StageBadge(this.stage, {super.key});
  final int stage;
  @override
  Widget build(BuildContext context) {
    final label = context.t('stage_${kStageKeys[stage.clamp(0, 3)]}');
    if (stage >= 3) return Pill.ok(label.toUpperCase());
    return Pill(label.toUpperCase(), bg: kAccent.withAlpha(45), fg: const Color(0xFFB98AFF));
  }
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(),
      style: TextStyle(color: context.pal.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.3));
}

class SelChip extends StatelessWidget {
  const SelChip(this.label, this.selected, this.onTap, {super.key});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? kAccent : p.card,
          border: Border.all(color: selected ? kAccent : p.border),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? Colors.white : p.text, fontWeight: FontWeight.w600, fontSize: 13)),
      ),
    );
  }
}

class Stepper2 extends StatelessWidget {
  const Stepper2({super.key, required this.value, required this.onChanged, this.min = 1, this.max = 999, this.step = 1, this.suffix = ''});
  final int value, min, max, step;
  final String suffix;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: value - step >= min ? () => onChanged(value - step) : null,
            icon: const Icon(Icons.remove_circle_outline)),
        Text('$value$suffix', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: value + step <= max ? () => onChanged(value + step) : null,
            icon: const Icon(Icons.add_circle_outline)),
      ]);
}

class PlatformPicker extends StatelessWidget {
  const PlatformPicker({super.key, required this.selected, required this.onChanged, this.single = false});
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;
  final bool single;

  @override
  Widget build(BuildContext context) {
    final all = [...kPlatformPresets, ...selected.where((e) => !kPlatformPresets.contains(e))];
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final n in all)
        SelChip(n, selected.contains(n), () {
          if (single) {
            onChanged(selected.contains(n) ? [] : [n]);
          } else {
            final l = [...selected];
            l.contains(n) ? l.remove(n) : l.add(n);
            onChanged(l);
          }
        }),
      ActionChip(
        label: Text('+ ${context.t('custom_platform')}'),
        onPressed: () async {
          final c = TextEditingController();
          final v = await showSheet<String>(
            context,
            (ctx) => Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: c,
                    autofocus: true,
                    decoration: InputDecoration(labelText: ctx.t('custom_platform'))),
                const SizedBox(height: 16),
                SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                        onPressed: () => Navigator.pop(ctx, c.text.trim()), child: Text(ctx.t('add')))),
              ]),
            ),
          );
          if (v == null || v.isEmpty || v.contains('|')) return;
          onChanged(single ? [v] : [...selected, if (!selected.contains(v)) v]);
        },
      ),
    ]);
  }
}

class DashedBox extends StatelessWidget {
  const DashedBox({super.key, required this.child, required this.color});
  final Widget child;
  final Color color;
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _Dash(color), child: child);
}

class _Dash extends CustomPainter {
  _Dash(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 7), paint);
        d += 12;
      }
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

class AvatarBadge extends StatelessWidget {
  const AvatarBadge({super.key, this.radius = 22});
  final double radius;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final a = app.avatar;
    final f = a.isEmpty ? null : File(Store.instance.abs(a));
    final img = (f != null && f.existsSync()) ? FileImage(f) : null;
    return CircleAvatar(
      radius: radius,
      backgroundColor: kAccent,
      backgroundImage: img,
      child: img == null
          ? Text(app.name.isEmpty ? '✦' : app.name.characters.first.toUpperCase(),
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: radius * .8))
          : null,
    );
  }
}

SnackBar snack(String msg) => SnackBar(content: Text(msg), duration: const Duration(seconds: 3));
void toast(BuildContext c, String msg) => ScaffoldMessenger.of(c).showSnackBar(snack(msg));

Future<T?> showSheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.pal.sheet,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SafeArea(top: false, child: SingleChildScrollView(child: builder(ctx))),
      ),
    );

Future<bool> confirmSheet(BuildContext context,
    {required String title, required String body, required String keep, required String danger}) async {
  final r = await showSheet<bool>(
    context,
    (ctx) => Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Text(body, style: TextStyle(color: ctx.pal.muted, fontSize: 15)),
        const SizedBox(height: 24),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(ctx, false), child: Text(keep))),
        const SizedBox(height: 10),
        SizedBox(
            width: double.infinity,
            child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: kBadBg, foregroundColor: kBadFg),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(danger))),
      ]),
    ),
  );
  return r == true;
}

String fmtDate(BuildContext c, DateTime d, String pattern) =>
    DateFormat(pattern, AppScope.of(c).lang).format(d);

String ago(BuildContext c, int ms) {
  final d = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms));
  if (d.inMinutes < 1) return c.t('just_now');
  if (d.inHours < 1) return '${d.inMinutes} ${c.t('m_ago')}';
  if (d.inDays < 1) return '${d.inHours} ${c.t('h_ago')}';
  return '${d.inDays} ${c.t('d_ago')}';
}
