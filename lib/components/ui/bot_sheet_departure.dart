import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/departure.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/service_navigation.dart';

/// 지도에서는 선택한 장소부터, 동선 미리보기에서는 직전 약속부터 계산한다.
Future<void> showDepartureSheet(
  BuildContext context, {
  required List<ModelPlace> stops,
  required int target,
  int? from,
}) async {
  final stop = stops[target];
  if (visitMinutes(stop.appointment) == null) return;
  var first = from ?? target - 1;
  if (from == null) {
    while (first > 0 && stops[first].visitTime == null) {
      first--;
    }
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DepartureSheet(
      target: stop,
      order: target + 1,
      previous: first < 0 ? null : stops[first].visitTime,
      via: target - first - 1,
    ),
  );
}

class _DepartureSheet extends StatefulWidget {
  const _DepartureSheet({
    required this.target,
    required this.order,
    required this.previous,
    required this.via,
  });
  final ModelPlace target;
  final int order;
  final String? previous;
  final int via;
  @override
  State<_DepartureSheet> createState() => _DepartureSheetState();
}

class _DepartureSheetState extends State<_DepartureSheet> {
  String _travel = '';
  int _buffer = 10;
  bool _failed = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final previous = widget.previous;
    final time = widget.target.visitTime!;
    final result = calculateDeparture(
      appointment: time,
      previousAppointment: previous,
      travelMinutes: int.tryParse(_travel) ?? 0,
      bufferMinutes: _buffer,
    );
    String duration(int minutes) => [
      if (minutes >= 60) l.leaveHours(minutes ~/ 60),
      if (minutes % 60 != 0) l.timingShift(minutes % 60),
    ].join(' ');
    final free = result?.freeMinutes;
    final text = previous == null || free == null
        ? null
        : free < 0
        ? l.leaveConflict(previous, duration(-free))
        : free == 0
        ? l.leaveTight(previous)
        : l.leaveRemaining(previous, duration(free));
    final danger = free != null && free <= 0;
    final directions = PlaceLinkTarget.ofPlace(
      widget.target,
      fallbackLabel: l.placeFallback,
    ).directionsUri;
    final small = AppTextStyles.subRegular.copyWith(color: c.inkSub);

    return BotSheetFrame(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.s,
          AppSpacing.screen,
          AppSpacing.xl,
        ),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.leaveTitle,
                    style: AppTextStyles.title.copyWith(color: c.ink),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(CupertinoIcons.xmark, size: 19),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l.leaveTarget(
                    time,
                    widget.target.userGivenName ?? l.placeLabel(widget.order),
                  ),
                  style: AppTextStyles.rowTitle.copyWith(color: c.ink),
                ),
                if (directions != null)
                  TextButton.icon(
                    key: const ValueKey('leave-directions'),
                    icon: const Icon(
                      CupertinoIcons.arrow_turn_up_right,
                      size: 18,
                    ),
                    label: Text(l.directions),
                    onPressed: () async {
                      FocusScope.of(context).unfocus();
                      final opened = await openMapUri(directions);
                      if (mounted) setState(() => _failed = !opened);
                    },
                  ),
              ],
            ),
            if (_failed)
              Text(l.directionsFailed, style: small.copyWith(color: c.danger)),
            Text(l.leaveGuide, style: small),
            if (widget.via > 0) Text(l.leaveVia(widget.via), style: small),
            const SizedBox(height: AppSpacing.l),
            TextField(
              key: const ValueKey('leave-minutes'),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              scrollPadding: const EdgeInsets.only(bottom: 180),
              onChanged: (value) => setState(() => _travel = value),
              decoration: InputDecoration(
                labelText: l.leaveMinutes,
                prefixIcon: const Icon(CupertinoIcons.clock),
                errorText: _travel.isNotEmpty && result == null
                    ? l.leaveLimit
                    : null,
                errorMaxLines: 4,
              ),
            ),
            const SizedBox(height: AppSpacing.m),
            Text(l.leaveBuffer, style: small),
            Wrap(
              spacing: AppSpacing.s,
              children: [
                for (final m in [0, 10, 20, 30])
                  ChoiceChip(
                    selected: _buffer == m,
                    label: Text(l.timingShift(m)),
                    onSelected: (_) => setState(() => _buffer = m),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.m),
            if (result != null)
              Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.l),
                  decoration: BoxDecoration(
                    color: danger ? c.coralWeak : c.ticket,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result.previousDay
                            ? l.leavePrevDay(result.clock)
                            : l.leaveBy(result.clock),
                        key: const ValueKey('leave-result'),
                        style: AppTextStyles.panelTitle.copyWith(
                          color: danger ? c.danger : c.ink,
                        ),
                      ),
                      if (text != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          text,
                          style: AppTextStyles.subStrong.copyWith(
                            color: danger ? c.danger : c.inkSub,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.s),
            Text(
              l.leavePreview,
              style: AppTextStyles.caption.copyWith(color: c.inkSub),
            ),
          ],
        ),
      ),
    );
  }
}
