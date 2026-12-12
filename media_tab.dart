import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../../services/local_storage_service.dart';
import 'studio_ctl.dart';

class MediaTab extends StatefulWidget {
  const MediaTab({super.key, required this.ctl});
  final StudioCtl ctl;
  @override
  State<MediaTab> createState() => _MediaTabState();
}

class _MediaTabState extends State<MediaTab> with AutomaticKeepAliveClientMixin {
  Project get p => widget.ctl.p;
  late final thumbText = TextEditingController(text: p.thumbText);
  List<MediaItem> media = [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await Repo.media.list(p.id!);
    if (mounted) setState(() => media = l);
  }

  @override
  void dispose() {
    thumbText.dispose();
    super.dispose();
  }

  Future<void> _pickThumb() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (x == null) return;
    final rel = await Store.instance.copyIn(x.path, 'thumbnails');
    await Store.instance.remove(p.thumbPath);
    p.thumbPath = rel;
    await Repo.projects.update(p);
    if (mounted) setState(() {});
  }

  Future<void> _removeThumb() async {
    await Store.instance.remove(p.thumbPath);
    p.thumbPath = null;
    await Repo.projects.update(p);
    if (mounted) setState(() {});
  }

  Future<void> _addFiles() async {
    final r = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (r == null) return;
    for (final f in r.files) {
      if (f.path == null) continue;
      final rel = await Store.instance.copyIn(f.path!, 'media');
      await Repo.media.add(p.id!, rel, f.name, await Store.instance.fileSize(rel));
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final pal = context.pal;
    final hasThumb = p.thumbPath != null && File(Store.instance.abs(p.thumbPath!)).existsSync();
    return ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 40), children: [
      Text(context.t('cover_thumb'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      AspectRatio(
        aspectRatio: 16 / 9,
        child: hasThumb
            ? ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.file(File(Store.instance.abs(p.thumbPath!)), fit: BoxFit.cover))
            : InkWell(
                onTap: _pickThumb,
                borderRadius: BorderRadius.circular(18),
                child: DashedBox(
                  color: pal.muted,
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.add_photo_alternate_outlined, size: 36, color: kAccent),
                      const SizedBox(height: 6),
                      Text(context.t('upload_hint'), style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(context.t('upload_rec'), style: TextStyle(color: pal.muted, fontSize: 12)),
                    ]),
                  ),
                ),
              ),
      ),
      if (hasThumb)
        Row(children: [
          TextButton(onPressed: _pickThumb, child: Text(context.t('change'))),
          TextButton(onPressed: _removeThumb, child: Text(context.t('remove'), style: const TextStyle(color: kBadFg))),
        ]),
      const SizedBox(height: 14),
      TextField(
        controller: thumbText,
        decoration: InputDecoration(labelText: context.t('thumb_text'), hintText: context.t('thumb_text_hint')),
        onChanged: (v) {
          p.thumbText = v;
          widget.ctl.changed();
        },
      ),
      const SizedBox(height: 24),
      Row(children: [
        Expanded(child: Text(context.t('project_media'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
        TextButton(onPressed: _addFiles, child: Text(context.t('add_files'))),
      ]),
      if (media.isEmpty) Text(context.t('no_media'), style: TextStyle(color: pal.muted)),
      for (final m in media) ...[
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            const Icon(Icons.insert_drive_file_outlined, color: kAccent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(fmtBytes(m.size), style: TextStyle(color: pal.muted, fontSize: 12)),
              ]),
            ),
            Pill.ok(context.t('offline').toUpperCase()),
            IconButton(
              icon: Icon(Icons.close, size: 18, color: pal.muted),
              onPressed: () async {
                await Repo.media.delete(m);
                _load();
              },
            ),
          ]),
        ),
        const SizedBox(height: 8),
      ],
    ]);
  }
}
