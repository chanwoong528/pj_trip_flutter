import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/service_navigation.dart';

typedef DayBounds = ({int? first, int? end, int reserve});

class _ClockField extends StatelessWidget {
  const _ClockField(
    this.label,
    this.value,
    this.defaultTime,
    this.onChanged, {
    super.key,
  });
  final String label;
  final int? value;
  final int defaultTime;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final initial = value ?? defaultTime;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: AppTextStyles.subStrong),
      subtitle: Text(
        value == null ? l.visitTimeNotSet : visitClock(value!),
        style: AppTextStyles.monoTime,
      ),
      trailing: value == null
          ? const Icon(CupertinoIcons.plus_circle)
          : IconButton(
              tooltip: l.planClear(label),
              icon: const Icon(CupertinoIcons.xmark_circle),
              onPressed: () => onChanged(null),
            ),
      onTap: () async {
        final t = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
        );
        if (t != null && context.mounted) onChanged(t.hour * 60 + t.minute);
      },
    );
  }
}

Future<T?> _sheet<T>(
  BuildContext context,
  Widget Function(BuildContext, StateSetter) build,
) => showModalBottomSheet<T>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => BotSheetFrame(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screen),
      child: StatefulBuilder(builder: build),
    ),
  ),
);

Future<DayBounds?> editDayBounds(
  BuildContext context,
  DayBounds initial,
  String lastName,
) {
  int? first = initial.first, end = initial.end;
  int reserve = initial.reserve;
  return _sheet<DayBounds>(context, (ctx, set) {
    final l = AppLocalizations.of(ctx);
    final c = AppColors.of(ctx);
    final deadline = end == null ? null : end! - reserve;
    final valid = deadline == null || deadline >= (first ?? 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.planBounds, style: AppTextStyles.title),
        const SizedBox(height: AppSpacing.s),
        Text(
          l.planBoundsHint(lastName),
          style: AppTextStyles.subRegular.copyWith(color: c.inkSub),
        ),
        _ClockField(
          l.planEarliest,
          first,
          540,
          (v) => set(() => first = v),
          key: const ValueKey('bounds-first'),
        ),
        _ClockField(
          l.planEnd,
          end,
          1080,
          (v) => set(() {
            end = v;
            if (v == null) reserve = 0;
          }),
          key: const ValueKey('bounds-end'),
        ),
        if (end != null) ...[
          Text(l.planReserve, style: AppTextStyles.subStrong),
          Wrap(
            spacing: AppSpacing.s,
            children: [
              for (final n in [0, 15, 30, 60, 90, 120, 180])
                ChoiceChip(
                  label: Text(l.paceMin(n)),
                  selected: reserve == n,
                  onSelected: (_) => set(() => reserve = n),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          Text(
            valid
                ? l.planReach(lastName, visitClock(deadline!))
                : l.planBoundsInvalid,
            style: AppTextStyles.subStrong.copyWith(
              color: valid ? c.coralText : c.danger,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.l),
        PrimaryButton(
          key: const ValueKey('bounds-apply'),
          label: l.save,
          onPressed: valid
              ? () => Navigator.pop<DayBounds>(ctx, (
                  first: first,
                  end: end,
                  reserve: reserve,
                ))
              : null,
        ),
      ],
    );
  });
}

/// 입력한 현지 영업시간만 사용한다. 링크를 눌렀을 때 지도 앱을 연다.
Future<StopPlan?> editStopPlan(
  BuildContext context, {
  required String name,
  required StopPlan initial,
  Uri? viewUri,
  bool editStay = false,
}) {
  int? open = initial.open, close = initial.close, stay = initial.stay;
  var closed = initial.closed;
  return _sheet<StopPlan>(context, (ctx, set) {
    final l = AppLocalizations.of(ctx);
    final c = AppColors.of(ctx);
    final weekdays = MaterialLocalizations.of(ctx).narrowWeekdays;
    final result = StopPlan(
      stay: stay,
      open: open,
      close: close,
      closed: closed,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(name, style: AppTextStyles.title),
        const SizedBox(height: AppSpacing.s),
        Text(
          l.planHoursHelp,
          style: AppTextStyles.subRegular.copyWith(color: c.inkSub),
        ),
        if (viewUri != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(CupertinoIcons.arrow_up_right_square),
              label: Text(l.planViewHours),
              onPressed: () async {
                if (!await openMapUri(viewUri) && ctx.mounted) {
                  showAppSnackBar(ctx, l.directionsFailed, isError: true);
                }
              },
            ),
          ),
        if (editStay) ...[
          const SizedBox(height: AppSpacing.m),
          TextFormField(
            key: const ValueKey('stop-stay'),
            initialValue: stay?.toString(),
            decoration: InputDecoration(
              labelText: l.paceStay,
              hintText: l.paceMin(30),
              helperText: l.paceHint,
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            onChanged: (v) => set(() => stay = int.tryParse(v)),
          ),
        ],
        _ClockField(
          l.planOpen,
          open,
          600,
          (v) => set(() => open = v),
          key: const ValueKey('hours-open'),
        ),
        _ClockField(
          l.planClose,
          close,
          1080,
          (v) => set(() => close = v),
          key: const ValueKey('hours-close'),
        ),
        Text(l.planDaysOff, style: AppTextStyles.subStrong),
        Wrap(
          spacing: 6,
          children: [
            for (var d = 0; d < 7; d++)
              FilterChip(
                key: ValueKey('closed-$d'),
                label: Text(weekdays[(d + 1) % 7]),
                selected: closed & (1 << d) != 0,
                showCheckmark: false,
                selectedColor: c.coralWeak,
                onSelected: (_) => set(() => closed ^= 1 << d),
              ),
          ],
        ),
        if (!result.valid)
          Text(
            stay != null && stay! >= 1440 ? l.paceRange(0) : l.planHoursInvalid,
            style: AppTextStyles.subRegular.copyWith(color: c.danger),
          ),
        const SizedBox(height: AppSpacing.m),
        PrimaryButton(
          key: const ValueKey('hours-apply'),
          label: l.save,
          onPressed: result.valid ? () => Navigator.pop(ctx, result) : null,
        ),
        if (initial.hasHours)
          TextButton(
            onPressed: () => Navigator.pop(
              ctx,
              initial.withStay(stay).valid
                  ? StopPlan(stay: stay)
                  : StopPlan(stay: initial.stay),
            ),
            child: Text(l.planClearHours),
          ),
      ],
    );
  });
}

String describeHours(BuildContext context, StopPlan plan) {
  final l = AppLocalizations.of(context);
  if (!plan.hasHours) return l.planHours;
  final days = MaterialLocalizations.of(context).narrowWeekdays;
  return [
    if (plan.open != null || plan.close != null)
      '${plan.open == null ? '…' : visitClock(plan.open!)}–${plan.close == null ? '…' : visitClock(plan.close!)}',
    if (plan.closed != 0)
      l.planOff(
        [
          for (var i = 1; i <= 7; i++)
            if (plan.isClosed(i)) days[i % 7],
        ].join(' · '),
      ),
  ].join('  ');
}
