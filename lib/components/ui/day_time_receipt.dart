import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/ticket_shape.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/trip_label.dart';

/// 시각과 고정 설정의 저장 결과. 개인의 고정 설정은 공지에 포함하지 않는다.
class DayTimeReceipt extends HookWidget {
  const DayTimeReceipt({
    super.key,
    required this.travel,
    required this.trip,
    required this.changes,
    this.lockChanges = const {},
    this.settingsChanged = false,
    required this.labelOverrides,
    required this.onRevert,
    required this.onDone,
  });

  final ModelTravel travel;
  final ModelTrip trip;
  final Map<int, String?> changes;
  final Map<int, bool> lockChanges;
  final bool settingsChanged;
  final Map<int, String> labelOverrides;
  final Future<void> Function() onRevert;
  final VoidCallback onDone;

  String _label(AppLocalizations l, int index) {
    final place = trip.places[index];
    final number = index + 1;
    final override = labelOverrides[place.id]?.trim() ?? '';
    final name = override.isNotEmpty
        ? override
        : place.userGivenName?.trim() ?? '';
    return name.isEmpty ? l.placeLabel(number) : '$number. $name';
  }

  String _notice(AppLocalizations l) {
    final lines = <String>[];
    // 변경분의 삽입 순서와 무관하게 저장 전 일정의 번호를 그대로 쓴다.
    for (final (index, place) in trip.places.indexed) {
      final after = changes[place.id];
      if (!changes.containsKey(place.id) || place.visitTime == after) continue;
      lines.add(
        '${_label(l, index)}  ${place.visitTime ?? l.visitTimeNotSet} → ${after ?? l.visitTimeNotSet}',
      );
    }
    if (lines.isEmpty) return '';
    final title = travel.travelName.trim();
    final header = [
      '[${l.timingChanges}]',
      if (title.isNotEmpty) title,
      formatTripLabel(
        dayLabel: l.dayLabel(trip.tripOrder),
        date: travel.dateOfTrip(trip.tripOrder),
        localeName: l.localeName,
      ),
    ].join(' · ');
    return [header, ...lines].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = _notice(l);
    final locks = [
      for (final (index, place) in trip.places.indexed)
        if (lockChanges[place.id] case final locked?)
          (
            label: _label(l, index),
            locked: locked,
            time: changes.containsKey(place.id)
                ? changes[place.id]
                : place.visitTime,
          ),
    ];
    final busy = useState(false);
    final copied = useState<String?>(null);
    final error = useState<String?>(null);

    Future<void> deliver({BuildContext? button}) async {
      if (busy.value || text.isEmpty) return;
      busy.value = true;
      error.value = null;
      try {
        if (button == null) {
          await Clipboard.setData(ClipboardData(text: text));
          if (context.mounted) copied.value = text;
        } else {
          await shareText(
            text,
            subject: l.timingChanges,
            sharePositionOrigin: globalRectOf(button),
          );
        }
      } catch (e) {
        logErrorSafely('Schedule update action failed', e);
        if (context.mounted) {
          error.value = button == null
              ? l.shareCopyFailed
              : l.meetingShareFailed;
        }
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    Future<void> revert() async {
      if (busy.value) return;
      busy.value = true;
      try {
        await onRevert();
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    final copy = Semantics(
      liveRegion: true,
      child: WeakButton(
        icon: copied.value == text
            ? CupertinoIcons.checkmark
            : CupertinoIcons.doc_on_doc,
        label: copied.value == text ? l.shareCopied : l.shareCopy,
        onPressed: busy.value ? null : () => deliver(),
      ),
    );
    final share = Builder(
      builder: (button) => PrimaryButton(
        label: l.timingSend,
        icon: CupertinoIcons.share,
        onPressed: busy.value ? null : () => deliver(button: button),
      ),
    );

    return LayoutBuilder(
      builder: (context, bounds) {
        final stacked =
            bounds.maxWidth < 340 ||
            MediaQuery.textScalerOf(context).scale(16) > 19;
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: bounds.maxHeight),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _NoticeTicket(
                        text: text,
                        locks: locks,
                        settingsChanged: settingsChanged,
                      ),
                      if (settingsChanged &&
                          (text.isNotEmpty || locks.isNotEmpty))
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.m),
                          child: Text(
                            l.paceSettingsSaved,
                            style: AppTextStyles.subStrong.copyWith(
                              color: colors.inkSub,
                            ),
                          ),
                        ),
                      if (error.value != null)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.m),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              error.value!,
                              style: AppTextStyles.caption.copyWith(
                                color: colors.danger,
                              ),
                            ),
                          ),
                        ),
                      if (text.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.l),
                        if (stacked) ...[
                          copy,
                          const SizedBox(height: AppSpacing.s),
                          share,
                        ] else
                          Row(
                            children: [
                              Expanded(flex: 2, child: copy),
                              const SizedBox(width: AppSpacing.s),
                              Expanded(flex: 3, child: share),
                            ],
                          ),
                      ],
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpacing.xl),
                      WeakButton(
                        label: l.timingDone,
                        onPressed: busy.value ? null : onDone,
                      ),
                      TextButton(
                        onPressed: busy.value ? null : revert,
                        child: Text(
                          locks.isEmpty && !settingsChanged
                              ? l.timingRevert
                              : l.timingRestoreAll,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NoticeTicket extends StatelessWidget {
  const _NoticeTicket({
    required this.text,
    required this.locks,
    required this.settingsChanged,
  });
  final bool settingsChanged;
  final String text;
  final List<({String label, bool locked, String? time})> locks;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: ShapeDecoration(
            color: colors.ink,
            shape: const TicketHalfBorder(
              isSeamAtBottom: true,
              cornerRadius: AppRadius.card,
            ),
          ),
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Row(
            children: [
              Icon(CupertinoIcons.checkmark_circle_fill, color: colors.onInk),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    text.isEmpty && locks.isEmpty && settingsChanged
                        ? l.paceSavedOnly
                        : text.isEmpty && locks.isNotEmpty
                        ? l.timingLockSaved
                        : l.timingSaved,
                    style: AppTextStyles.title.copyWith(color: colors.onInk),
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: ShapeDecoration(
            color: colors.ticket,
            shape: TicketHalfBorder(
              isSeamAtBottom: false,
              cornerRadius: AppRadius.card,
              side: BorderSide(color: colors.line),
            ),
          ),
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final lock in locks)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      Icon(
                        lock.locked
                            ? CupertinoIcons.lock_fill
                            : CupertinoIcons.lock_open,
                        size: AppSizes.icon,
                        color: colors.ink,
                      ),
                      const SizedBox(width: AppSpacing.s),
                      Expanded(
                        child: Text(
                          '${lock.label} · ${lock.time ?? l.visitTimeNotSet} · ${lock.locked ? l.timingLock : l.timingUnlock}',
                          style: AppTextStyles.subStrong.copyWith(
                            color: colors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (text.isEmpty && locks.isEmpty && settingsChanged)
                Text(l.paceSettingsSaved, style: AppTextStyles.subStrong)
              else if (text.isNotEmpty || locks.isEmpty) ...[
                if (locks.isNotEmpty)
                  Divider(color: colors.line, height: AppSpacing.xl),
                TicketCodeLabel(l.sharePreviewTitle),
                const SizedBox(height: AppSpacing.m),
                SelectableText(
                  text.isEmpty ? l.shareNothingToSend : text,
                  key: const ValueKey('timing-preview'),
                  style: AppTextStyles.body.copyWith(color: colors.ink),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
