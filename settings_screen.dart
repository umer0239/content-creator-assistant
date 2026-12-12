import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/widgets.dart';
import '../../services/backup_service.dart';
import '../../services/local_storage_service.dart';
import '../../services/notification_service.dart';
import '../profile/profile_screen.dart';
import 'guide_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool busy = false;

  Future<Map<String, int>> _sizes() async => {
        'profile': await Store.instance.folderSize('profile'),
        'thumbs': await Store.instance.folderSize('thumbnails'),
        'media': await Store.instance.folderSize('media'),
        'library': await Store.instance.folderSize('library'),
        'db': await Store.instance.fileSize('creatorflow.db'),
      };

  Future<void> _export() async {
    setState(() => busy = true);
    try {
      final path = await BackupService.export();
      if (!mounted) return;
      setState(() => busy = false);
      await Share.shareXFiles([XFile(path)], text: 'CreatorFlow backup');
    } catch (_) {
      if (mounted) toast(context, context.t('export_fail'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _restore() async {
    final app = AppScope.read(context);
    final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['zip']);
    final path = r?.files.single.path;
    if (path == null || !mounted) return;
    final ok = await confirmSheet(context,
        title: context.t('restore_q'), body: context.t('restore_body'), keep: context.t('cancel'), danger: context.t('restore_backup'));
    if (!ok || !mounted) return;
    setState(() => busy = true);
    final done = await BackupService.restore(path);
    await app.load();
    app.bump();
    await Notifs.instance.sync();
    if (!mounted) return;
    setState(() => busy = false);
    toast(context, context.t(done ? 'restore_ok' : 'restore_fail'));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.pal;
    final speedIdx = kSpeeds.indexOf(app.tpSpeed).clamp(0, kSpeeds.length - 1);
    Widget h(String k) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8), child: Text(context.t(k), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)));

    return ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 40), children: [
      Text(context.t('nav_settings'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      AppCard(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
        child: Row(children: [
          const AvatarBadge(radius: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(app.name.isEmpty ? context.t('settings_profile') : app.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              if (app.handle.isNotEmpty) Text('@${app.handle}', style: TextStyle(color: p.muted)),
              const SizedBox(height: 4),
              Text('🔒 ${context.t('stored_note')}', style: TextStyle(color: kOkFg, fontSize: 11, fontWeight: FontWeight.w600)),
            ]),
          ),
          const Icon(Icons.chevron_right),
        ]),
      ),
      const SizedBox(height: 12),
      AppCard(
        color: kAccent.withAlpha(30),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.t('studio_hero'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(context.t('studio_sub'), style: TextStyle(color: p.muted)),
        ]),
      ),
      h('language'),
      SegmentedButton<String>(
        segments: const [ButtonSegment(value: 'en', label: Text('English')), ButtonSegment(value: 'am', label: Text('አማርኛ'))],
        selected: {app.lang},
        onSelectionChanged: (s) async {
          await app.setSetting('lang', s.first);
          Notifs.instance.sync();
        },
      ),
      h('appearance'),
      SegmentedButton<String>(
        segments: [
          ButtonSegment(value: 'dark', label: Text(context.t('midnight')), icon: const Icon(Icons.dark_mode_outlined)),
          ButtonSegment(value: 'light', label: Text(context.t('daylight')), icon: const Icon(Icons.light_mode_outlined)),
        ],
        selected: {app.dark ? 'dark' : 'light'},
        onSelectionChanged: (s) => app.setSetting('theme', s.first),
      ),
      h('def_speed'),
      Row(children: [
        Text('${kSpeeds[speedIdx]}x', style: const TextStyle(fontWeight: FontWeight.w800)),
        Expanded(
          child: Slider(
            min: 0,
            max: (kSpeeds.length - 1).toDouble(),
            divisions: kSpeeds.length - 1,
            value: speedIdx.toDouble(),
            onChanged: (v) => app.setSetting('tp_speed', '${kSpeeds[v.round()]}'),
          ),
        ),
      ]),
      h('def_size'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final s in kFontSizes) SelChip('$s', app.tpSize == s, () => app.setSetting('tp_size', '$s')),
      ]),
      h('reminders'),
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.t('reminders_on')),
            value: app.remindersOn,
            onChanged: (v) async {
              await app.setSetting('reminders', v ? '1' : '0');
              if (v) await Notifs.instance.requestPermission();
              await Notifs.instance.sync();
            },
          ),
          if (app.remindersOn) ...[
            Align(alignment: Alignment.centerLeft, child: Text(context.t('lead_time'), style: TextStyle(color: p.muted))),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final e in {0: 'lead_at', 15: 'lead_15', 60: 'lead_1h', 1440: 'lead_1d'}.entries)
                SelChip(context.t(e.value), app.leadMin == e.key, () async {
                  await app.setSetting('lead_min', '${e.key}');
                  await Notifs.instance.sync();
                }),
            ]),
            const SizedBox(height: 8),
          ],
        ]),
      ),
      h('storage'),
      FutureBuilder<Map<String, int>>(
        future: _sizes(),
        builder: (context, snap) {
          final m = snap.data;
          if (m == null) return const LinearProgressIndicator();
          final total = m.values.fold<int>(0, (a, b) => a + b);
          Widget row(String k, int v) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [Expanded(child: Text(context.t(k))), Text(fmtBytes(v), style: TextStyle(color: p.muted))]),
              );
          return AppCard(
            child: Column(children: [
              row('st_profile', m['profile']!),
              row('st_thumbs', m['thumbs']!),
              row('st_media', m['media']!),
              row('st_library', m['library']!),
              row('st_db', m['db']!),
              const Divider(),
              Row(children: [
                Expanded(child: Text(context.t('st_total'), style: const TextStyle(fontWeight: FontWeight.w800))),
                Text(fmtBytes(total), style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
            ]),
          );
        },
      ),
      h('backup'),
      Text(context.t('backup_hint'), style: TextStyle(color: p.muted, fontSize: 13)),
      const SizedBox(height: 10),
      if (busy) const LinearProgressIndicator(),
      Row(children: [
        Expanded(child: FilledButton.icon(onPressed: busy ? null : _export, icon: const Icon(Icons.upload_file), label: Text(context.t('export_backup')))),
        const SizedBox(width: 10),
        Expanded(child: OutlinedButton.icon(onPressed: busy ? null : _restore, icon: const Icon(Icons.download), label: Text(context.t('restore_backup')))),
      ]),
      const SizedBox(height: 22),
      AppCard(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GuideScreen())),
        child: Row(children: [
          const Icon(Icons.menu_book_outlined, color: kAccent),
          const SizedBox(width: 12),
          Expanded(child: Text(context.t('how_to_use'), style: const TextStyle(fontWeight: FontWeight.w800))),
          const Icon(Icons.chevron_right),
        ]),
      ),
    ]);
  }
}
