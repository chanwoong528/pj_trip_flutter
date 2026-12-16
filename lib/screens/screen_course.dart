import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/departure_landscape.dart';
import 'package:pj_trip/components/ui/pin_route_sketch.dart';
import 'package:pj_trip/components/ui/ticket_shape.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/constant/example_course.dart';
import 'package:pj_trip/domain/day_route.dart';
import 'package:pj_trip/domain/course_plan.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_course_plan.dart';
import 'package:pj_trip/services/course_reader.dart';
import 'package:pj_trip/services/service_navigation.dart';
import 'package:pj_trip/utils/route_distance.dart';
import 'package:pj_trip/utils/safe_log.dart';

/// 여행 생성 화면에서 다시 열 때 선택을 복원한다. 저장소에는 확정한 일정만 보낸다.
/// 취소한 편집은 반영하지 않도록 확인 버튼을 누를 때만 새 스냅샷으로 교체한다.
class CourseEditorSession {
  _CourseDraft? _draft;
}

typedef _CourseDraft = ({
  TravelCourse original,
  Map<CourseStop, CourseStop> edits,
  Set<CourseStop> skipped,
  int? day,
  bool keepTimes,
  bool suggest,
  bool example,
  bool list,
  String input,
});

/// 사용자 확인 전에는 저장, 장소 검색, 지도 앱 실행을 하지 않는다.
Future<TravelCourse?> pickCourse(
  BuildContext context, {
  TravelCourse? initial,
  CourseEditorSession? session,
  String? addToDay,
  PlaceCandidate? appendCity,
  bool startWithList = false,
  bool? isKorea,
  Future<void> Function(CourseDay)? onAppend,
}) => Navigator.push<TravelCourse>(
  context,
  MaterialPageRoute(
    builder: (_) => ScreenCourse(
      initial: initial,
      session: session,
      addToDay: addToDay,
      appendCity: appendCity,
      startWithList: startWithList,
      isKorea: isKorea,
      onAppend: onAppend,
    ),
  ),
);

class ScreenCourse extends StatefulWidget {
  const ScreenCourse({
    super.key,
    this.initial,
    this.session,
    this.addToDay,
    this.appendCity,
    this.startWithList = false,
    this.isKorea,
    this.onAppend,
  });
  final Future<void> Function(CourseDay)? onAppend;
  final TravelCourse? initial;
  final CourseEditorSession? session;
  final String? addToDay;
  final PlaceCandidate? appendCity;
  final bool startWithList;
  final bool? isKorea;
  @override
  State<ScreenCourse> createState() => _ScreenCourseState();
}

class _ScreenCourseState extends State<ScreenCourse> {
  final _input = TextEditingController();
  final _edits = <CourseStop, CourseStop>{};
  final _skipped = <CourseStop>{};
  late TravelCourse? _course = widget.initial;
  late bool _list = widget.addToDay != null || widget.startWithList;
  int? _day;
  bool _times = true;
  bool _suggest = false;
  String? _error;
  bool _pasting = false;
  bool _example = false;
  bool _empty = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final draft = widget.session?._draft;
    if (draft == null) return;
    _course = draft.original;
    _edits.addAll(draft.edits);
    _skipped.addAll(draft.skipped);
    _day = draft.day;
    _times = draft.keepTimes;
    _suggest = draft.suggest;
    _example = draft.example;
    _list = draft.list;
    _input.text = draft.input;
    _empty = draft.input.isEmpty;
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    if (_pasting) return;
    setState(() => _pasting = true);
    try {
      final old = _input.text;
      final list = _list;
      final value = await Clipboard.getData(Clipboard.kTextPlain);
      if (!mounted || _input.text != old || _list != list || _course != null) {
        return;
      }
      final text = value?.text;
      if (text == null || text.trim().isEmpty) {
        setState(
          () => _error = AppLocalizations.of(context).pastePlaceUnavailable,
        );
      } else if (text.length > maxCourseTextLength) {
        setState(() => _error = AppLocalizations.of(context).courseTooLong);
      } else {
        _input.text = text;
        _empty = false;
        _read();
      }
    } on Exception {
      if (mounted) {
        setState(
          () => _error = AppLocalizations.of(context).pastePlaceUnavailable,
        );
      }
    } finally {
      if (mounted) setState(() => _pasting = false);
    }
  }

  void _showCourse(TravelCourse course, {bool example = false}) {
    FocusScope.of(context).unfocus();
    setState(() {
      _course = course;
      _example = example;
      _error = null;
      _day = widget.addToDay == null ? null : course.days.first.number;
      _times = true;
      _skipped.clear();
      _edits.clear();
      _suggest = false;
    });
  }

  void _backToInput() {
    setState(() {
      _course = null;
      _example = false;
    });
  }

  void _read() {
    FocusScope.of(context).unfocus();
    final l = AppLocalizations.of(context);
    try {
      _showCourse((_list ? readPlaceList : readSharedCourse)(_input.text));
    } on CourseLineError catch (error) {
      final lines = RegExp(r'\r\n?|\n').allMatches(_input.text).toList();
      final start = error.line == 1 ? 0 : lines[error.line - 2].end;
      final end = error.line <= lines.length
          ? lines[error.line - 1].start
          : _input.text.length;
      _input.selection = TextSelection(baseOffset: start, extentOffset: end);
      setState(
        () => _error = _list
            ? l.courseMapLine(error.line)
            : l.courseBadLine(error.line),
      );
    } on CourseInputError catch (error) {
      setState(
        () => _error = switch (error) {
          CourseInputError.tooLong => l.courseTooLong,
          CourseInputError.tooMany => l.courseTooMany,
          CourseInputError.namesOnly => l.courseListError,
          CourseInputError.format => l.courseInputError,
        },
      );
    }
  }

  CourseStop _edited(CourseStop original) {
    final edited = _edits[original] ?? original;
    return _times ? edited : edited.withTime(null);
  }

  Future<void> _edit(CourseStop original) async {
    final result = await showDialog<CourseStop>(
      context: context,
      builder: (_) =>
          _EditStop(stop: _edits[original] ?? original, times: _times),
    );
    if (result == null || !mounted) return;
    setState(() {
      _edits[original] = result;
      _suggest = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final course = _course;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final target = widget.addToDay;
    final visible =
        course?.days.where((d) => _day == null || _day == d.number).toList() ??
        <CourseDay>[];
    final chosen = <CourseDay>[];
    for (final d in visible) {
      final keep = d.indices
          .where((i) => !_skipped.contains(d.stops[i]))
          .toList();
      if (keep.isNotEmpty) {
        chosen.add(
          d.project(keep, [for (final i in keep) _edited(d.stops[i])]),
        );
      }
    }
    final selected = chosen.expand((d) => d.stops);
    final count = selected.length;
    bool mismatched(CourseStop stop) =>
        widget.isKorea != null && !stop.compatibleWith(widget.isKorea!);
    final wrongRegion =
        selected.any(mismatched) ||
        (selected.any((s) => !s.compatibleWith(false)) &&
            selected.any((s) => !s.compatibleWith(true)));
    final single = chosen.length == 1 && visible.length == 1
        ? chosen.first
        : null;
    final comparison =
        single != null &&
            single.stops.length >= 3 &&
            single.stops.every((s) => s.place.pin != null)
        ? compareCourseOrder(
            single.stops,
            [for (final s in single.stops) s.place.pin],
            single.indices,
            settings: single.schedule,
          )
        : null;
    final plan = comparison?.route;
    final usingPlan = _suggest && plan != null && plan.changed;
    final orders = usingPlan ? plan.order : null;
    Future<void> complete({bool locate = false}) async {
      if (_saving) return;
      final output = orders != null && single != null
          ? [
              single.project(
                orders,
                orders.map((i) => single.stops[i].afterReorder).toList(),
              ),
            ]
          : chosen;
      var result = course!.withDays(output);
      if (locate && widget.appendCity != null) {
        final planned = await planCourse(
          context,
          course: result,
          city: widget.appendCity!,
          allowDays: false,
        );
        if (!context.mounted || planned == null) return;
        result = planned;
      }
      if (widget.onAppend != null) {
        setState(() => _saving = true);
        try {
          await widget.onAppend!(result.days.single);
        } catch (error) {
          logErrorSafely('Failed to add course', error);
          if (context.mounted) {
            setState(() => _saving = false);
            showAppSnackBar(context, l.errorOccurred, isError: true);
          }
          return;
        }
      }
      if (!context.mounted) return;
      widget.session?._draft = (
        original: course,
        edits: Map.unmodifiable(_edits),
        skipped: Set.unmodifiable(_skipped),
        day: _day,
        keepTimes: _times,
        suggest: usingPlan,
        example: _example,
        list: _list,
        input: _input.text,
      );
      Navigator.pop(context, result);
    }

    final reviewingInput = course != null && widget.initial == null;
    final compact =
        MediaQuery.sizeOf(context).height < 640 ||
        MediaQuery.textScalerOf(context).scale(16) > 20;
    final guide = Text(
      _list ? l.courseListGuide : l.coursePasteGuide,
      style: AppTextStyles.body.copyWith(color: colors.ink),
    );
    return PopScope<TravelCourse>(
      canPop: !_saving && !reviewingInput,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !_saving && reviewingInput) _backToInput();
      },
      child: AbsorbPointer(
        absorbing: _saving,
        child: Scaffold(
          appBar: AppBar(
            title: Text(course == null ? l.courseImportTitle : l.courseReview),
            actions: [
              if (keyboard && course == null)
                IconButton(
                  tooltip: l.courseReview,
                  icon: const Icon(CupertinoIcons.check_mark_circled_solid),
                  onPressed: _pasting ? null : _read,
                ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              key: ValueKey(course == null),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.m,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              children: [
                if (course == null) ...[
                  Wrap(
                    spacing: AppSpacing.s,
                    children: [
                      for (final list in [false, true])
                        ChoiceChip(
                          key: ValueKey('course-source-$list'),
                          label: Text(
                            list ? l.courseListSource : l.courseShareSource,
                          ),
                          selected: _list == list,
                          onSelected: (_) => setState(() {
                            _list = list;
                            _error = null;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.l),
                  if (!compact) ...[
                    guide,
                    const SizedBox(height: AppSpacing.m),
                  ],
                  TextField(
                    key: const ValueKey('course-input'),
                    controller: _input,
                    minLines: compact ? 3 : 6,
                    maxLines: 10,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.newline,
                    onChanged: (text) {
                      final empty = text.trim().isEmpty;
                      if (_error != null || empty != _empty) {
                        setState(() {
                          _empty = empty;
                          _error = null;
                        });
                      }
                    },
                    decoration: InputDecoration(
                      hintText: _list
                          ? l.courseListExample
                          : l.courseTextExample,
                      errorText: _error,
                      errorMaxLines: 5,
                      hintMaxLines: compact ? 3 : 6,
                      filled: true,
                      fillColor: colors.ticket,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s),
                  Row(
                    children: [
                      Icon(
                        CupertinoIcons.lock,
                        color: colors.inkMuted,
                        size: 14,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          l.courseInputPrivacy,
                          style: AppTextStyles.caption.copyWith(
                            color: colors.inkSub,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (compact) ...[const SizedBox(height: AppSpacing.m), guide],
                  if (target == null && !_list && _empty && !keyboard) ...[
                    const SizedBox(height: AppSpacing.xl),
                    _ExampleTicket(
                      onTap: () => _showCourse(
                        busanExampleCourse(
                          Localizations.localeOf(context).languageCode,
                        ),
                        example: true,
                      ),
                    ),
                  ],
                ] else ...[
                  if (course.title.isNotEmpty)
                    Text(
                      course.title,
                      style: AppTextStyles.panelTitle.copyWith(
                        color: colors.ink,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _example ? l.courseExampleNotice : l.coursePrivacy,
                    style: AppTextStyles.subRegular.copyWith(
                      color: colors.inkSub,
                    ),
                  ),
                  if (course.days.length > 1) ...[
                    const SizedBox(height: AppSpacing.l),
                    Text(
                      l.courseChooseDay,
                      style: AppTextStyles.fieldLabel.copyWith(
                        color: colors.inkSub,
                      ),
                    ),
                    Wrap(
                      spacing: AppSpacing.s,
                      children: [
                        for (final value in <int?>[
                          if (target == null) null,
                          ...course.days.map((d) => d.number),
                        ])
                          ChoiceChip(
                            label: Text(
                              value == null ? l.courseAll : l.dayLabel(value),
                            ),
                            selected: _day == value,
                            onSelected: (_) => setState(() {
                              _day = value;
                              _suggest = false;
                            }),
                          ),
                      ],
                    ),
                  ],
                  if (course.stops.any((p) => (_edits[p] ?? p).time != null))
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l.courseKeepTime),
                      value: _times,
                      onChanged: (v) => setState(() {
                        _times = v;
                        _suggest = false;
                      }),
                    ),
                  if (comparison?.after != null && plan?.changed != true)
                    Text(
                      comparison!.after!.missing > 0
                          ? l.timedUnknown
                          : comparison.after!.hasBuffer
                          ? l.timedCourse
                          : l.timedBlocked,
                      style: AppTextStyles.subRegular.copyWith(
                        color: comparison.after!.hasBuffer
                            ? colors.inkSub
                            : colors.danger,
                      ),
                    ),
                  if (plan != null && plan.changed)
                    _CourseComparison(
                      plan: plan,
                      timed: comparison?.after != null,
                      points: [
                        for (final stop in single!.stops) stop.place.pin!,
                      ],
                      suggest: usingPlan,
                      onSelect: (v) => setState(() => _suggest = v),
                    ),
                  const SizedBox(height: AppSpacing.s),
                  Text(
                    l.courseReviewInfo,
                    style: AppTextStyles.caption.copyWith(color: colors.inkSub),
                  ),
                  for (final day in visible) ...[
                    const SizedBox(height: AppSpacing.m),
                    _CourseRows(
                      day: day,
                      skipped: _skipped,
                      edit: _edit,
                      edited: _edited,
                      mismatched: mismatched,
                      order: orders,
                      toggle: (stop, on) => setState(() {
                        _suggest = false;
                        if (on) {
                          _skipped.remove(stop);
                        } else {
                          _skipped.add(stop);
                        }
                      }),
                    ),
                  ],
                  if (widget.initial == null || !_empty)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: _backToInput,
                        label: Text(
                          _example ? l.courseExampleBack : l.courseEditInput,
                        ),
                        icon: const Icon(CupertinoIcons.pencil, size: 18),
                      ),
                    ),
                ],
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.s,
              AppSpacing.screen,
              AppSpacing.m,
            ),
            child: course == null
                ? PrimaryButton(
                    key: const ValueKey('course-read'),
                    label: _empty ? l.coursePasteText : l.courseReview,
                    icon: _empty ? CupertinoIcons.doc_on_clipboard : null,
                    isLoading: _pasting,
                    onPressed: _empty ? _paste : _read,
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (wrongRegion)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.s),
                          child: Text(
                            l.courseMix,
                            style: AppTextStyles.caption.copyWith(
                              color: colors.danger,
                            ),
                          ),
                        ),
                      if (widget.appendCity != null &&
                          !wrongRegion &&
                          selected.any((s) => !s.linked))
                        TextButton.icon(
                          key: const ValueKey('append-match'),
                          icon: const Icon(CupertinoIcons.location),
                          label: Text(l.coursePlanNow),
                          onPressed: () => complete(locate: true),
                        ),
                      PrimaryButton(
                        key: const ValueKey('course-accept'),
                        isLoading: _saving,
                        label: target == null
                            ? l.courseSaveCount(count)
                            : l.courseAddCount(target, count),
                        onPressed: count == 0 || wrongRegion ? null : complete,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _ExampleTicket extends StatelessWidget {
  const _ExampleTicket({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    const stubWidth = 84.0;
    final shape = MiniTicketBorder(
      cornerRadius: AppRadius.card,
      stubWidth: stubWidth,
      side: BorderSide(color: c.line),
    );
    return Material(
      color: c.ticket,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('try-busan-course'),
        onTap: onTap,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.l,
                AppSpacing.l,
                stubWidth + AppSpacing.m,
                AppSpacing.l,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const TicketCodeLabel('PUS  ·  DAY 01'),
                  const SizedBox(height: AppSpacing.s),
                  Text(
                    l.courseExampleTitle,
                    style: AppTextStyles.rowTitle.copyWith(color: c.ink),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l.courseExampleDetail,
                    style: AppTextStyles.caption.copyWith(color: c.inkSub),
                  ),
                ],
              ),
            ),
            const Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: stubWidth,
              child: CustomPaint(painter: DepartureLandscape('PUS')),
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseComparison extends StatelessWidget {
  const _CourseComparison({
    required this.plan,
    required this.timed,
    required this.points,
    required this.suggest,
    required this.onSelect,
  });
  final DayRoutePlan plan;
  final bool timed;
  final List<GeoPoint> points;
  final bool suggest;
  final ValueChanged<bool> onSelect;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.l),
      decoration: BoxDecoration(
        color: colors.ticket,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.s,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l.courseRouteDiff(
                  routeDistance(plan.beforeMeters!),
                  routeDistance(plan.afterMeters!),
                ),
                style: AppTextStyles.rowTitle.copyWith(color: colors.ink),
              ),
              Text(
                plan.improved
                    ? l.routeShorter(
                        routeDistance(plan.beforeMeters! - plan.afterMeters!),
                      )
                    : l.timedDetour,
                style: AppTextStyles.subStrong.copyWith(
                  color: colors.coralText,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          PinRouteSketch(
            key: const ValueKey('course-sketch'),
            suggested: suggest,
            points: suggest ? [for (final i in plan.order) points[i]] : points,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            timed ? l.timedCourse : l.routeBasis,
            style: AppTextStyles.caption.copyWith(color: colors.inkSub),
          ),
          const SizedBox(height: AppSpacing.s),
          Wrap(
            spacing: AppSpacing.s,
            children: [
              for (final use in [false, true])
                ChoiceChip(
                  label: Text(
                    use ? l.courseRouteShorter : l.courseRouteOriginal,
                  ),
                  selected: suggest == use,
                  onSelected: (_) => onSelect(use),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CourseRows extends StatelessWidget {
  const _CourseRows({
    required this.day,
    required this.skipped,
    required this.edit,
    required this.edited,
    required this.mismatched,
    required this.order,
    required this.toggle,
  });
  final CourseDay day;
  final Set<CourseStop> skipped;
  final ValueChanged<CourseStop> edit;
  final CourseStop Function(CourseStop) edited;
  final bool Function(CourseStop) mismatched;
  final List<int>? order;
  final void Function(CourseStop, bool) toggle;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final active = day.stops.where((s) => !skipped.contains(s)).toList();
    final rows = order == null
        ? day.stops
        : [
            for (final index in order!) active[index],
            ...day.stops.where(skipped.contains),
          ];
    final included = rows.where((stop) => !skipped.contains(stop));
    final numbers = {for (final (i, stop) in included.indexed) stop: i + 1};
    return Material(
      color: colors.ticket,
      borderRadius: BorderRadius.circular(AppRadius.card),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.l,
              AppSpacing.m,
              AppSpacing.l,
              AppSpacing.s,
            ),
            child: Text(
              '${l.dayLabel(day.number)}  ·  ${l.tripPlaceCount(active.length)}',
              style: AppTextStyles.subStrong.copyWith(color: colors.coralText),
            ),
          ),
          for (final original in rows)
            Builder(
              builder: (context) {
                final stop = edited(original);
                final enabled = !skipped.contains(original);
                final source = switch (stop.place.provider) {
                  PlaceProvider.kakao => l.courseKakao,
                  PlaceProvider.google => l.courseGoogle,
                  PlaceProvider.pin => l.courseConfirmedPin,
                  PlaceProvider.unlinked => l.courseNamedOnly,
                };
                return Column(
                  children: [
                    Divider(height: 1, color: colors.line),
                    Row(
                      children: [
                        Checkbox(
                          value: enabled,
                          onChanged: (v) => toggle(original, v ?? false),
                          semanticLabel: l.courseSelect(stop.name),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => edit(original),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                0,
                                AppSpacing.m,
                                AppSpacing.m,
                                AppSpacing.m,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          stop.name,
                                          style: AppTextStyles.rowTitle
                                              .copyWith(
                                                color: enabled
                                                    ? colors.ink
                                                    : colors.inkMuted,
                                                decoration: enabled
                                                    ? null
                                                    : TextDecoration
                                                          .lineThrough,
                                              ),
                                        ),
                                        Text(
                                          enabled
                                              ? '${numbers[original]}  ·  $source'
                                              : source,
                                          style: AppTextStyles.caption.copyWith(
                                            color: mismatched(stop)
                                                ? colors.danger
                                                : colors.inkSub,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (stop.time != null)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.s,
                                      ),
                                      child: Text(
                                        stop.displayTime!,
                                        style: AppTextStyles.monoTime.copyWith(
                                          color: colors.ink,
                                        ),
                                      ),
                                    ),
                                  Icon(
                                    CupertinoIcons.chevron_forward,
                                    color: colors.inkMuted,
                                    size: 14,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _EditStop extends StatefulWidget {
  const _EditStop({required this.stop, required this.times});
  final CourseStop stop;
  final bool times;
  @override
  State<_EditStop> createState() => _EditStopState();
}

class _EditStopState extends State<_EditStop> {
  late final _name = TextEditingController(text: widget.stop.name);
  late final _time = TextEditingController(text: widget.stop.time);
  bool _unlink = false;
  bool _mapFailed = false;
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _name.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final place = widget.stop.place;
    final pin = place.pin;
    final uri = PlaceLinkTarget(
      provider: place.provider,
      providerPlaceId: place.providerPlaceId,
      label: widget.stop.name,
      pin: pin,
    ).viewUri;
    return AlertDialog(
      scrollable: true,
      title: Text(l.courseEditStop),
      content: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              decoration: InputDecoration(labelText: l.searchPlaceHint),
              validator: (s) => s == null || s.trim().isEmpty
                  ? l.courseNameEmpty
                  : s.trim().length > maxCourseNameLength
                  ? l.courseTooLong
                  : null,
            ),
            if (widget.times) ...[
              const SizedBox(height: AppSpacing.l),
              TextFormField(
                controller: _time,
                onChanged: (_) => setState(() {}),
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                  labelText: l.visitTime,
                  hintText: '14:30',
                  helperText: l.courseTimeHint,
                  errorMaxLines: 3,
                ),
                validator: (s) =>
                    (s ?? '').trim().isNotEmpty &&
                        visitMinutes(s?.trim()) == null
                    ? l.courseTimeInvalid
                    : null,
              ),
              if (visitMinutes(_time.text.trim()) != null)
                TextButton(
                  onPressed: () => setState(() {
                    _name.text = '${_time.text.trim()} ${_name.text}';
                    _time.clear();
                  }),
                  child: Text(l.courseNoTime),
                ),
            ],
            if (widget.stop.linked) ...[
              const SizedBox(height: AppSpacing.s),
              if (pin != null)
                Text(
                  '${pin.lat.toStringAsFixed(5)}, ${pin.lng.toStringAsFixed(5)}',
                  style: AppTextStyles.caption,
                ),
              if (uri != null)
                TextButton.icon(
                  icon: const Icon(CupertinoIcons.map, size: 18),
                  label: Text(l.openInMap),
                  onPressed: () async {
                    FocusScope.of(context).unfocus();
                    final opened = await openMapUri(uri);
                    if (mounted) setState(() => _mapFailed = !opened);
                  },
                ),
              if (_mapFailed)
                Text(
                  l.directionsFailed,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.of(context).danger,
                  ),
                ),
              Text(l.meetingLinkUnchanged, style: AppTextStyles.caption),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _unlink,
                onChanged: (v) => setState(() => _unlink = v ?? false),
                title: Text(l.courseNamedOnly),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            final name = _name.text.trim();
            final time = _time.text.trim();
            final value = time.isEmpty ? null : time;
            final stop = widget.stop;
            Navigator.pop(
              context,
              !_unlink && name == stop.name
                  ? stop.withTime(value)
                  : CourseStop(
                      _unlink
                          ? NewPlace.nameOnly(name)
                          : stop.place.withName(name),
                      time: value,
                      estimated: stop.estimated && value == stop.time,
                      plan: stop.plan,
                    ),
            );
          },
          child: Text(l.save),
        ),
      ],
    );
  }
}
