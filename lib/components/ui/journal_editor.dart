import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/trip_label.dart';

const _moods = ['happy', 'calm', 'excited', 'tired', 'wistful'];

String journalMoodLabel(AppLocalizations l, String mood) => switch (mood) {
  'happy' => l.journalMoodHappy,
  'calm' => l.journalMoodCalm,
  'excited' => l.journalMoodExcited,
  'tired' => l.journalMoodTired,
  'wistful' => l.journalMoodWistful,
  _ => '',
};

IconData journalMoodIcon(String mood) => switch (mood) {
  'happy' => CupertinoIcons.sun_max,
  'calm' => CupertinoIcons.wind,
  'excited' => CupertinoIcons.sparkles,
  'tired' => CupertinoIcons.moon,
  'wistful' => CupertinoIcons.cloud_drizzle,
  _ => CupertinoIcons.heart,
};

/// 글이나 기분을 실제로 저장한 경우에만 true로 돌아온다.
Future<bool> showJournalEditor(
  BuildContext context, {
  required PhotoDay day,
  required Future<void> Function(String journal, String? mood) onSave,
  ModelPhoto? cover,
}) async {
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      fullscreenDialog: true,
      builder: (_) => _JournalEditor(
        day: day,
        onSave: onSave,
        cover: cover?.tripId == day.tripId ? cover : null,
      ),
    ),
  );
  return saved ?? false;
}

class _JournalEditor extends StatefulWidget {
  const _JournalEditor({required this.day, required this.onSave, this.cover});

  final PhotoDay day;
  final ModelPhoto? cover;
  final Future<void> Function(String journal, String? mood) onSave;

  @override
  State<_JournalEditor> createState() => _JournalEditorState();
}

class _JournalEditorState extends State<_JournalEditor> {
  late final _text = TextEditingController(text: widget.day.trip.journal);
  late String? _mood = widget.day.trip.mood;
  bool _saving = false;
  bool _confirming = false;
  bool _failed = false;
  bool _textEdited = false;

  String get _journal => _text.text.trim();
  bool get _changed => _textEdited || _mood != widget.day.trip.mood;

  void _edit(String text) {
    final edited = text.trim() != widget.day.trip.journal.trim();
    if (edited == _textEdited && !_failed) return;
    setState(() {
      _textEdited = edited;
      _failed = false;
    });
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<bool> _confirm({required bool clear}) async {
    _confirming = true;
    final l = AppLocalizations.of(context);
    try {
      return await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              scrollable: true,
              title: Text(
                clear ? l.journalClearTitle : l.discardChangesTitle,
                style: AppTextStyles.headline,
              ),
              content: clear ? Text(l.journalClearBody) : null,
              actions: [
                DialogButtonRow(
                  cancelLabel: l.keepEditing,
                  onCancel: () => Navigator.pop(ctx, false),
                  confirmLabel: clear ? l.delete : l.discardChanges,
                  onConfirm: () => Navigator.pop(ctx, true),
                  isDanger: true,
                ),
              ],
            ),
          ) ??
          false;
    } finally {
      _confirming = false;
    }
  }

  Future<void> _close() async {
    if (_saving || _confirming) return;
    if (_changed && !await _confirm(clear: false)) return;
    if (mounted) Navigator.pop(context, false);
  }

  Future<void> _save() async {
    if (_saving || _confirming || !_changed) return;
    if (_journal.isEmpty && _mood == null && !await _confirm(clear: true)) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.onSave(_journal, _mood);
    } catch (error) {
      logErrorSafely('Journal save failed', error);
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return PopScope<bool>(
      canPop: !_saving && !_changed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: _saving ? null : _close,
            tooltip: MaterialLocalizations.of(context).closeButtonLabel,
            icon: const Icon(CupertinoIcons.xmark),
          ),
          title: Text(
            l.journalEditorTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.m),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: c.ink,
                  foregroundColor: c.onInk,
                  minimumSize: const Size(70, 38),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
                ),
                onPressed: _saving || !_changed ? null : _save,
                child: _saving
                    ? CupertinoActivityIndicator(color: c.inkSub)
                    : Text(l.save, style: AppTextStyles.button),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                children: [
                  if (_failed)
                    Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screen,
                          AppSpacing.s,
                          AppSpacing.screen,
                          0,
                        ),
                        child: Text(
                          l.journalSaveFailed,
                          style: AppTextStyles.sub.copyWith(color: c.danger),
                        ),
                      ),
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screen,
                        vertical: AppSpacing.xxl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _DateHeader(day: widget.day, cover: widget.cover),
                          const SizedBox(height: AppSpacing.xxl),
                          Text(
                            l.journalMoodPrompt,
                            style: AppTextStyles.subStrong.copyWith(
                              color: c.inkSub,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s),
                          _MoodPicker(
                            selected: _mood,
                            onChanged: _saving
                                ? null
                                : (mood) {
                                    setState(() {
                                      _mood = mood == _mood ? null : mood;
                                      _failed = false;
                                    });
                                  },
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          _Notebook(
                            controller: _text,
                            readOnly: _saving,
                            onChanged: _edit,
                          ),
                          const SizedBox(height: AppSpacing.m),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                CupertinoIcons.lock,
                                color: c.inkMuted,
                                size: 16,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  l.journalPrivate,
                                  style: AppTextStyles.caption.copyWith(
                                    color: c.inkSub,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DateHeader extends StatelessWidget {
  const _DateHeader({required this.day, this.cover});

  final PhotoDay day;
  final ModelPhoto? cover;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final date = day.date;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (date != null) ...[
                Text(
                  l.dayChip(padDayNumber(day.tripOrder)),
                  style: AppTextStyles.monoLabelLarge.copyWith(color: c.inkSub),
                ),
                const SizedBox(height: AppSpacing.s),
              ],
              Text(
                date == null
                    ? l.dayLabel(day.tripOrder)
                    : DateFormat.yMMMEd(l.localeName).format(date),
                style: AppTextStyles.panelTitle.copyWith(color: c.ink),
              ),
            ],
          ),
        ),
        if (cover case final photo?) ...[
          const SizedBox(width: AppSpacing.l),
          Transform.rotate(
            angle: .06,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.ticket,
                boxShadow: AppShadows.ticket,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(5, 5, 5, 13),
                child: PhotoFileImage.thumbnail(
                  relativePath: photo.filePath,
                  semanticLabel: l.journalPhotoHint,
                  size: 76,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _MoodPicker extends StatelessWidget {
  const _MoodPicker({required this.selected, required this.onChanged});

  final String? selected;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final textSize = MediaQuery.textScalerOf(context).scale(12);
    return LayoutBuilder(
      builder: (_, constraints) {
        final width = constraints.maxWidth;
        final slots = (width / (textSize * 4.5)).floor();
        final columns = slots >= 5 ? 5 : slots.clamp(1, 3);
        return Wrap(
          alignment: WrapAlignment.center,
          runSpacing: AppSpacing.xs,
          children: [
            for (final mood in _moods)
              SizedBox(
                width: width / columns,
                child: Semantics(
                  selected: selected == mood,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.s,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
                      foregroundColor: selected == mood ? c.ink : c.inkSub,
                      backgroundColor: selected == mood ? c.coralWeak : null,
                    ),
                    onPressed: onChanged == null
                        ? null
                        : () => onChanged!(mood),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          journalMoodIcon(mood),
                          size: 24,
                          color: selected == mood ? c.coral : null,
                        ),
                        const SizedBox(height: AppSpacing.s),
                        Text(
                          journalMoodLabel(l, mood),
                          style: AppTextStyles.micro,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Notebook extends StatelessWidget {
  const _Notebook({
    required this.controller,
    required this.readOnly,
    required this.onChanged,
  });

  final TextEditingController controller;
  final bool readOnly;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final style = AppTextStyles.cityTitle.copyWith(
      color: c.ink,
      fontSize: 18,
      fontWeight: FontWeight.w400,
      height: 1.95,
    );
    // 실제 글자 크기와 동일한 행간으로 줄을 맞춘다.
    final painter = TextPainter(
      text: TextSpan(text: '가', style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final spacing = painter.preferredLineHeight;
    painter.dispose();
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.l,
        AppSpacing.l,
        AppSpacing.l,
        AppSpacing.xxl,
      ),
      decoration: BoxDecoration(
        color: c.ticket,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.floating,
      ),
      child: CustomPaint(
        painter: _Rules(spacing, c.line),
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          readOnly: readOnly,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          textCapitalization: TextCapitalization.sentences,
          minLines: 9,
          maxLines: null,
          scrollPhysics: const NeverScrollableScrollPhysics(),
          style: style,
          strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
          cursorColor: c.coral,
          decoration: InputDecoration(
            isCollapsed: true,
            filled: false,
            contentPadding: EdgeInsets.zero,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            hintText: l.journalHint,
            hintMaxLines: 4,
            hintStyle: style.copyWith(color: c.inkMuted),
          ),
        ),
      ),
    );
  }
}

class _Rules extends CustomPainter {
  const _Rules(this.spacing, this.color);

  final double spacing;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (spacing <= 0) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = .7;
    for (var y = spacing; y <= size.height + .5; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_Rules oldDelegate) =>
      oldDelegate.spacing != spacing || oldDelegate.color != color;
}
