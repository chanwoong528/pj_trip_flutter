import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/memory_pass.dart';
import 'package:pj_trip/store/journal_memories.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/trip_label.dart';

/// 하루의 확정 사진과 방문한 곳만 편집한다. 원래 일기의 표지와 내용은 그대로다.
class ScreenMemoryPass extends ConsumerStatefulWidget {
  const ScreenMemoryPass({super.key, required this.memory});
  final JournalMemory memory;
  @override
  ConsumerState<ScreenMemoryPass> createState() => _ScreenMemoryPassState();
}

class _ScreenMemoryPassState extends ConsumerState<ScreenMemoryPass> {
  late final _selected = {
    for (final p in widget.memory.trip.places)
      if (p.visited) p.id,
  };
  final _note = TextEditingController();
  ModelPhoto? _chosen;
  ui.Image? _image;
  int _load = 0;
  bool _failed = false;
  bool _includeDate = false;
  bool _sendText = false;
  bool _invite = false;
  bool _busy = false;
  String? _copied;

  @override
  void initState() {
    super.initState();
    _chosen = widget.memory.cover;
    if (_chosen != null) _readImage(_chosen!);
  }

  @override
  void dispose() {
    _load++;
    _image?.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _readImage(ModelPhoto photo) async {
    final request = ++_load;
    try {
      final files = await ref.read(photoRepositoryProvider).filesForShare(
        widget.memory.trip.id,
        [photo],
      );
      if (!mounted || request != _load) return;
      final image = await loadPassPhoto(files.single);
      if (!mounted || request != _load) {
        image.dispose();
        return;
      }
      setState(() => _image = image);
    } catch (e) {
      logErrorSafely('Memory pass photo unavailable', e);
      if (mounted && request == _load) setState(() => _failed = true);
    }
  }

  void _pick(ModelPhoto? photo) {
    if (_busy || (!_failed && photo == _chosen)) return;
    _load++;
    _image?.dispose();
    setState(() {
      _image = null;
      _chosen = photo;
      _failed = false;
    });
    if (photo != null) _readImage(photo);
  }

  Future<void> _copy(String text) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) setState(() => _copied = text);
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          AppLocalizations.of(context).shareCopyFailed,
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share(
    BuildContext button,
    MemoryPass pass,
    String? text,
  ) async {
    if (_busy || (_chosen != null && _image == null)) return;
    setState(() => _busy = true);
    FocusScope.of(context).unfocus();
    final l = AppLocalizations.of(context);
    final photo = _chosen;
    try {
      if (photo != null) {
        // 미리보기 후 선택한 사진이 없어졌다면 다른 사진으로 바꿔 보내지 않는다.
        await ref.read(photoRepositoryProvider).filesForShare(
          widget.memory.trip.id,
          [photo],
        );
        if (!mounted) return;
      }
      final rendered = await pass.render();
      rendered.image.dispose();
      if (!button.mounted || ModalRoute.of(button)?.isCurrent != true) return;
      const name = 'memory-pass.png';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(rendered.png, mimeType: 'image/png', name: name),
          ],
          fileNameOverrides: const [name],
          text: text,
          sharePositionOrigin: globalRectOf(button),
        ),
      );
    } catch (e) {
      logErrorSafely('Share memory pass failed', e);
      if (mounted) showAppSnackBar(context, l.cardShareFailed, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final memory = widget.memory;
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final loading = _chosen != null && _image == null && !_failed;
    final course = visitedCourse(memory, _selected, l);
    final pass = MemoryPass(
      course: course,
      l10n: l,
      photo: _image,
      date: _includeDate ? memory.date : null,
      note: _note.text,
    );
    final attach = _sendText && pass.stops.isNotEmpty;
    final text = attach ? pass.courseText(guide: _invite) : null;
    final missing = pass.stops
        .where((p) => p.providerPlaceId == null && p.pin == null)
        .length;
    final secondary = AppTextStyles.caption.copyWith(color: c.inkSub);
    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.l, bottom: AppSpacing.s),
      child: Text(title, style: AppTextStyles.headline.copyWith(color: c.ink)),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.memoryPass)),
      body: SafeArea(
        bottom: false,
        top: false,
        child: AbsorbPointer(
          absorbing: _busy,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.s,
              AppSpacing.screen,
              AppSpacing.xl,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 352),
                        child: Semantics(
                          image: true,
                          label:
                              '${l.memoryPass} · ${course.travelName} · ${l.journalVisited(pass.stops.length)}',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: AspectRatio(
                              aspectRatio: 360 / pass.height,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  CustomPaint(
                                    key: const ValueKey('memory-preview'),
                                    painter: MemoryPassPainter(pass),
                                  ),
                                  if (loading)
                                    ColoredBox(
                                      color: c.bg.withValues(alpha: .8),
                                      child: const Center(
                                        child: CupertinoActivityIndicator(),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.m),
                    Text(l.memoryPassGuide, style: secondary),
                    if (memory.photos.isNotEmpty) ...[
                      section(l.memoryPassPhoto),
                      if (_failed)
                        Text(
                          l.memoryPassPhotoFailed,
                          style: secondary.copyWith(color: c.danger),
                        ),
                      SizedBox(
                        height: 76,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: memory.photos.length + 1,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: AppSpacing.s),
                          itemBuilder: (_, i) {
                            final photo = i == 0 ? null : memory.photos[i - 1];
                            final active = _chosen == photo;
                            final label = photo == null
                                ? l.memoryPassNoPhoto
                                : l.memoryPassPickPhoto(i);
                            return Semantics(
                              selected: active,
                              button: true,
                              label: label,
                              child: InkWell(
                                onTap: () => _pick(photo),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.control,
                                ),
                                child: Container(
                                  width: 78,
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.control,
                                    ),
                                    border: Border.all(
                                      width: 2,
                                      color: active ? c.coral : c.line,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: ExcludeSemantics(
                                      child: photo == null
                                          ? Center(
                                              child: Text(
                                                label,
                                                textAlign: TextAlign.center,
                                                style: secondary,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            )
                                          : PhotoFileImage.thumbnail(
                                              relativePath: photo.filePath,
                                              semanticLabel: label,
                                              size: 66,
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.l),
                    TextField(
                      key: const ValueKey('memory-caption'),
                      controller: _note,
                      maxLength: 48,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: l.memoryPassNote,
                        hintText: l.memoryPassNoteHint,
                      ),
                    ),
                    if (memory.date != null)
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.memoryPassDate),
                        value: _includeDate,
                        onChanged: (v) => setState(() => _includeDate = v),
                      ),
                    if (memory.trip.places.any((p) => p.visited)) ...[
                      section(l.memoryPassPlaces),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final (i, p) in memory.trip.places.indexed)
                            if (p.visited)
                              FilterChip(
                                key: ValueKey('memory-place-${p.id}'),
                                selected: _selected.contains(p.id),
                                selectedColor: c.coralWeak,
                                showCheckmark: true,
                                checkmarkColor: c.coralText,
                                labelStyle: AppTextStyles.monoChip.copyWith(
                                  color: _selected.contains(p.id)
                                      ? c.ink
                                      : c.inkSub,
                                ),
                                label: Text(
                                  p.userGivenName ?? l.placeLabel(i + 1),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onSelected: (value) => setState(() {
                                  if (value) {
                                    _selected.add(p.id);
                                  } else {
                                    _selected.remove(p.id);
                                  }
                                  if (_selected.isEmpty) _sendText = false;
                                }),
                              ),
                        ],
                      ),
                      if (_selected.length > 4)
                        Text(l.memoryPassCap, style: secondary),
                      if (_selected.isNotEmpty)
                        SwitchListTile.adaptive(
                          key: const ValueKey('memory-attach-course'),
                          contentPadding: EdgeInsets.zero,
                          title: Text(l.memoryPassAttach),
                          value: _sendText,
                          onChanged: (v) => setState(() => _sendText = v),
                        ),
                    ] else ...[
                      const SizedBox(height: AppSpacing.m),
                      Text(l.memoryPassNoStops, style: secondary),
                    ],
                    if (text != null) ...[
                      Text(l.memoryPassTextInfo, style: secondary),
                      if (missing > 0)
                        Text(
                          l.shareMissingLinks(missing),
                          style: secondary.copyWith(color: c.coralText),
                        ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.courseIncludeGuide),
                        value: _invite,
                        onChanged: (v) => setState(() => _invite = v),
                      ),
                      Text(
                        l.memoryPassPreview,
                        style: AppTextStyles.fieldLabel.copyWith(
                          color: c.inkSub,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.ticket,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.m),
                          child: SelectableText(
                            text,
                            key: const ValueKey('memory-course-text'),
                            style: AppTextStyles.subRegular.copyWith(
                              color: c.ink,
                            ),
                          ),
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          onPressed: () => _copy(text),
                          icon: Icon(
                            _copied == text
                                ? CupertinoIcons.checkmark
                                : CupertinoIcons.doc_on_doc,
                            size: 18,
                          ),
                          label: Text(
                            _copied == text ? l.shareCopied : l.memoryPassCopy,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Builder(
          builder: (button) => PrimaryButton(
            key: const ValueKey('memory-share'),
            label: attach ? l.memoryPassShareBoth : l.memoryPassShare,
            icon: CupertinoIcons.share,
            isLoading: _busy,
            onPressed: loading || _failed || _busy
                ? null
                : () => _share(button, pass, text),
          ),
        ),
      ),
    );
  }
}
