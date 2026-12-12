import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/widgets.dart';
import '../../services/local_storage_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final AppState app = AppScope.read(context);
  late final name = TextEditingController(text: app.name);
  late final handle = TextEditingController(text: app.handle);
  late final bio = TextEditingController(text: app.bio);
  late final footer = TextEditingController(text: app.footer);
  late final tags = TextEditingController(text: app.tags);
  final deb = Debouncer();

  @override
  void dispose() {
    deb.dispose();
    for (final c in [name, handle, bio, footer, tags]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save(String k, String v) => deb.run(() => app.setSetting(k, v), 300);

  Future<void> _photo() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800);
    if (x == null) return;
    final rel = await Store.instance.copyIn(x.path, 'profile');
    final old = app.avatar;
    await app.setSetting('profile_avatar', rel);
    if (old.isNotEmpty) await Store.instance.remove(old);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = context.pal;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('settings_profile'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 40), children: [
        Pill.ok('🔒 ${context.t('stored_note')}'),
        const SizedBox(height: 18),
        Center(
          child: Stack(children: [
            const AvatarBadge(radius: 48),
            Positioned(
              right: 0,
              bottom: 0,
              child: InkWell(
                onTap: _photo,
                child: const CircleAvatar(radius: 16, backgroundColor: kAccent, child: Icon(Icons.camera_alt, size: 16, color: Colors.white)),
              ),
            ),
          ]),
        ),
        Center(child: TextButton(onPressed: _photo, child: Text(context.t('p_photo')))),
        const SizedBox(height: 8),
        TextField(controller: name, decoration: InputDecoration(labelText: context.t('p_name')), onChanged: (v) => _save('profile_name', v.trim())),
        const SizedBox(height: 12),
        TextField(controller: handle, decoration: InputDecoration(labelText: context.t('p_handle'), prefixText: '@'), onChanged: (v) => _save('profile_handle', v.trim().replaceFirst('@', ''))),
        const SizedBox(height: 12),
        TextField(controller: bio, minLines: 2, maxLines: 4, decoration: InputDecoration(labelText: context.t('p_bio')), onChanged: (v) => _save('profile_bio', v)),
        const SizedBox(height: 18),
        Eyebrow(context.t('p_platforms')),
        const SizedBox(height: 8),
        PlatformPicker(selected: a.profilePlatforms, onChanged: (l) => a.setSetting('profile_platforms', l.join('|'))),
        const SizedBox(height: 18),
        AppCard(
          child: Row(children: [
            Expanded(child: Text(context.t('p_weekly'), style: const TextStyle(fontWeight: FontWeight.w700))),
            Stepper2(value: a.weeklyGoal, min: 0, max: 21, suffix: ' ${context.t('per_week')}', onChanged: (v) => a.setSetting('profile_weekly', '$v')),
          ]),
        ),
        const SizedBox(height: 10),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(context.t('p_wpm'), style: const TextStyle(fontWeight: FontWeight.w700))),
              Stepper2(value: a.wpm, min: 60, max: 240, step: 5, suffix: ' WPM', onChanged: (v) => a.setSetting('profile_wpm', '$v')),
            ]),
            Text(context.t('p_wpm_hint'), style: TextStyle(color: p.muted, fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 18),
        TextField(controller: footer, minLines: 3, maxLines: 8, decoration: InputDecoration(labelText: context.t('p_footer')), onChanged: (v) => _save('profile_footer', v)),
        const SizedBox(height: 12),
        TextField(controller: tags, minLines: 1, maxLines: 4, decoration: InputDecoration(labelText: context.t('p_tags'), hintText: '#creator #video'), onChanged: (v) => _save('profile_tags', v)),
      ]),
    );
  }
}
