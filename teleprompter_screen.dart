import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../core/app_state.dart';
import '../../core/constants.dart';

class TeleprompterScreen extends StatefulWidget {
  const TeleprompterScreen({super.key, required this.title, required this.script, required this.wpm});
  final String title, script;
  final int wpm;
  @override
  State<TeleprompterScreen> createState() => _TeleprompterScreenState();
}

class _TeleprompterScreenState extends State<TeleprompterScreen> with SingleTickerProviderStateMixin {
  final sc = ScrollController();
  final elapsed = ValueNotifier<Duration>(Duration.zero);
  late final Ticker ticker;
  Duration? last;
  bool playing = false, mirror = false, countdownOn = true, inited = false;
  int? cd;
  Timer? cdTimer;
  double speed = 1.0;
  int size = 32;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    ticker = createTicker(_tick)..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!inited) {
      inited = true;
      final app = AppScope.read(context);
      speed = app.tpSpeed.clamp(0.5, 2.0);
      size = kFontSizes.contains(app.tpSize) ? app.tpSize : 32;
    }
  }

  @override
  void dispose() {
    ticker.dispose();
    cdTimer?.cancel();
    sc.dispose();
    elapsed.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  double get _pps => 26 * speed * math.pow(size / 32, 2);

  void _tick(Duration now) {
    final dt = last == null ? 0.0 : (now - last!).inMicroseconds / 1e6;
    last = now;
    if (!playing || dt <= 0) return;
    elapsed.value += Duration(microseconds: (dt * 1e6).round());
    if (!sc.hasClients) return;
    final pos = sc.position;
    if (pos.isScrollingNotifier.value) return; // finger is in control
    final next = sc.offset + dt * _pps;
    if (next >= pos.maxScrollExtent) {
      sc.jumpTo(pos.maxScrollExtent);
      setState(() => playing = false);
    } else {
      sc.jumpTo(next);
    }
  }

  void _toggle() {
    if (playing) {
      setState(() => playing = false);
      return;
    }
    if (cd != null) {
      cdTimer?.cancel();
      setState(() => cd = null);
      return;
    }
    final atStart = elapsed.value == Duration.zero && (!sc.hasClients || sc.offset < 2);
    if (countdownOn && atStart) {
      setState(() => cd = 3);
      cdTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        if (cd! <= 1) {
          t.cancel();
          setState(() {
            cd = null;
            playing = true;
          });
        } else {
          setState(() => cd = cd! - 1);
        }
      });
    } else {
      setState(() => playing = true);
    }
  }

  void _reset() {
    cdTimer?.cancel();
    if (sc.hasClients) sc.jumpTo(0);
    elapsed.value = Duration.zero;
    setState(() {
      playing = false;
      cd = null;
    });
  }

  String _fmt(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  List<InlineSpan> _spans(String s) {
    final re = RegExp(r'\[[^\]]+\]');
    final out = <InlineSpan>[];
    var i = 0;
    for (final m in re.allMatches(s)) {
      if (m.start > i) out.add(TextSpan(text: s.substring(i, m.start)));
      out.add(TextSpan(text: m.group(0), style: const TextStyle(color: Color(0xFFB98AFF), fontWeight: FontWeight.w800)));
      i = m.end;
    }
    if (i < s.length) out.add(TextSpan(text: s.substring(i)));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final words = widget.script.trim().isEmpty ? 0 : widget.script.trim().split(RegExp(r'\s+')).length;
    final estMin = math.max(1, (words / widget.wpm).ceil());
    final speedIdx = kSpeeds.indexOf(speed).clamp(0, kSpeeds.length - 1);
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Theme(
          data: ThemeData.dark(useMaterial3: true).copyWith(scaffoldBackgroundColor: Colors.black),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
              child: Row(children: [
                IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(context.t('teleprompter'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                    Text(widget.title.isEmpty ? context.t('untitled') : widget.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: playing ? kBadBg : kOkBg, borderRadius: BorderRadius.circular(99)),
                  child: Text(playing ? context.t('recording') : context.t('ready_record'),
                      style: TextStyle(color: playing ? kBadFg : kOkFg, fontSize: 10, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 10),
                ValueListenableBuilder<Duration>(
                  valueListenable: elapsed,
                  builder: (_, d, __) => Text('${_fmt(d)} / ${estMin.toString().padLeft(2, '0')}:00',
                      style: const TextStyle(color: Colors.white, fontFeatures: [FontFeature.tabularFigures()], fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
            Expanded(
              child: widget.script.trim().isEmpty
                  ? Center(child: Text(context.t('empty_script'), style: const TextStyle(color: Colors.white54)))
                  : LayoutBuilder(builder: (context, c) {
                      final h = c.maxHeight;
                      return Stack(children: [
                        SingleChildScrollView(
                          controller: sc,
                          padding: EdgeInsets.fromLTRB(24, h * .38, 24, h * .62),
                          child: Transform.flip(
                            flipX: mirror,
                            child: RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: TextStyle(color: Colors.white, fontSize: size.toDouble(), height: 1.55, fontWeight: FontWeight.w600),
                                children: _spans(widget.script),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 8,
                          right: 8,
                          top: h * .38 - 6,
                          height: size * 1.55 * 2 + 12,
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                color: kAccent.withAlpha(36),
                                border: Border.all(color: kAccent.withAlpha(150), width: 1.5),
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                        if (cd != null)
                          Positioned.fill(
                            child: Container(
                              color: Colors.black54,
                              alignment: Alignment.center,
                              child: Text('$cd', style: const TextStyle(color: Colors.white, fontSize: 120, fontWeight: FontWeight.w900)),
                            ),
                          ),
                      ]);
                    }),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              decoration: const BoxDecoration(color: Color(0xFF13131F), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  Text('${context.t('speed')} ${speed.toString()}x',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  Expanded(
                    child: Slider(
                      min: 0,
                      max: (kSpeeds.length - 1).toDouble(),
                      divisions: kSpeeds.length - 1,
                      value: speedIdx.toDouble(),
                      onChanged: (v) => setState(() => speed = kSpeeds[v.round()]),
                    ),
                  ),
                ]),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white24)),
                    onPressed: () => setState(() => size = kFontSizes[(kFontSizes.indexOf(size) + 1) % kFontSizes.length]),
                    child: Text('Aa $size'),
                  ),
                  IconButton(
                    tooltip: context.t('reset'),
                    onPressed: _reset,
                    icon: const Icon(Icons.replay, color: Colors.white),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(130, 56), shape: const StadiumBorder()),
                    onPressed: _toggle,
                    child: Text(playing ? context.t('pause') : (cd != null ? context.t('cancel') : context.t('start')),
                        style: const TextStyle(fontSize: 16)),
                  ),
                  IconButton(
                    tooltip: context.t('mirror'),
                    onPressed: () => setState(() => mirror = !mirror),
                    icon: Icon(Icons.flip, color: mirror ? kAccent : Colors.white),
                  ),
                  IconButton(
                    tooltip: context.t('countdown'),
                    onPressed: () => setState(() => countdownOn = !countdownOn),
                    icon: Icon(Icons.timer_3_select, color: countdownOn ? kAccent : Colors.white54),
                  ),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
