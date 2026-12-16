import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/itinerary_cards.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/trip_label.dart';

/// 공유 미리보기에서 고른 범위와 그 화면에서 적은 장소 이름을 그대로 쓴다.
Future<void> showItineraryCards(
  BuildContext context, {
  required ModelTravel travel,
  required Map<int, String> labelOverrides,
  int? preferredId,
}) async {
  final l10n = AppLocalizations.of(context);
  final pages = buildItineraryCards(
    travel: travel,
    labelOverrides: labelOverrides,
    l10n: l10n,
  );
  if (pages.isEmpty) return;
  FocusScope.of(context).unfocus();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CardSheet(
      pages: pages,
      l10n: l10n,
      directions: shareDirections(travel, l10n.placeLabel, labelOverrides),
      preferredId: preferredId,
    ),
  );
}

class _CardSheet extends StatefulWidget {
  const _CardSheet({
    required this.pages,
    required this.l10n,
    required this.directions,
    this.preferredId,
  });

  final List<ItineraryCardPage> pages;
  final AppLocalizations l10n;
  final List<ShareDirection> directions;
  final int? preferredId;

  @override
  State<_CardSheet> createState() => _CardSheetState();
}

class _CardSheetState extends State<_CardSheet> {
  int _index = 0;
  RenderedCard? _card;
  bool _renderFailed = false;
  bool _sharing = false;
  int? _prepared;
  bool _shareFailed = false;
  int? _attach;
  List<ShareDirection> get _options => widget.directions
      .where(
        (d) =>
            d.day == _page.day && _page.stops.any((s) => s.number == d.number),
      )
      .toList();

  ItineraryCardPage get _page => widget.pages[_index];
  bool get _busy => _sharing || (_card == null && !_renderFailed);

  @override
  void initState() {
    super.initState();
    final preferred = widget.directions
        .where((d) => d.id == widget.preferredId)
        .firstOrNull;
    if (preferred != null) {
      final index = widget.pages.indexWhere(
        (p) =>
            p.day == preferred.day &&
            p.stops.any((s) => s.number == preferred.number),
      );
      if (index >= 0) _index = index;
    }
    unawaited(_render());
  }

  @override
  void dispose() {
    _card?.image.dispose();
    super.dispose();
  }

  void _open(int index) {
    if (_busy) return;
    _card?.image.dispose();
    setState(() {
      _card = null;
      _renderFailed = false;
      _shareFailed = false;
      _index = index;
      _attach = null;
    });
    unawaited(_render());
  }

  Future<void> _render() async {
    try {
      final card = await renderItineraryCard(_page, widget.l10n);
      if (!mounted) {
        card.image.dispose();
        return;
      }
      setState(() => _card = card);
    } catch (error) {
      logErrorSafely('Itinerary image rendering failed', error);
      if (mounted) setState(() => _renderFailed = true);
    }
  }

  Future<void> _share(BuildContext buttonContext, {bool all = false}) async {
    final card = _card;
    if (card == null || _sharing) return;
    final direction = _options.where((s) => s.id == _attach).firstOrNull;
    setState(() {
      _sharing = true;
      _prepared = all ? 0 : null;
      _shareFailed = false;
    });
    try {
      final files = <XFile>[];
      final names = <String>[];
      await for (final file in itineraryAttachments(
        pages: widget.pages,
        l10n: widget.l10n,
        selected: _index,
        preview: card.png,
        all: all,
      )) {
        if (!mounted) return;
        names.add(file.name);
        files.add(
          XFile.fromData(file.png, mimeType: 'image/png', name: file.name),
        );
        if (all) setState(() => _prepared = files.length);
      }
      if (!buttonContext.mounted ||
          ModalRoute.of(buttonContext)?.isCurrent != true) {
        return;
      }
      await SharePlus.instance.share(
        ShareParams(
          files: files,
          text: direction == null
              ? null
              : directionNote(
                  direction,
                  widget.l10n.dayLabel,
                  widget.l10n.localeName,
                ),
          fileNameOverrides: names,
          sharePositionOrigin: globalRectOf(buttonContext),
        ),
      );
    } catch (error) {
      logErrorSafely('Itinerary image sharing failed', error);
      if (mounted) setState(() => _shareFailed = true);
    } finally {
      if (mounted) {
        setState(() {
          _sharing = false;
          _prepared = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = widget.l10n;
    final material = MaterialLocalizations.of(context);
    final pages = widget.pages.length;
    final options = _options;
    return BotSheetFrame(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.s,
          AppSpacing.screen,
          AppSpacing.l,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // 작은 화면과 큰 글자에서도 공유 버튼과 페이지 이동은 고정한다.
                  final height = math.max(
                    240.0,
                    math.min(580.0, constraints.maxHeight - 100),
                  );
                  return SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.itineraryCards,
                                style: AppTextStyles.cityTitle.copyWith(
                                  color: colors.ink,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: material.closeButtonLabel,
                              onPressed: _sharing
                                  ? null
                                  : () => Navigator.pop(context),
                              icon: const Icon(CupertinoIcons.xmark),
                            ),
                          ],
                        ),
                        Text(
                          l10n.cardPrivacy,
                          style: AppTextStyles.caption.copyWith(
                            color: colors.inkSub,
                          ),
                        ),
                        if (options.isNotEmpty) ...[
                          SwitchListTile.adaptive(
                            key: const ValueKey('card-attach-directions'),
                            contentPadding: EdgeInsets.zero,
                            value: _attach != null,
                            title: Text(
                              l10n.cardAddLink,
                              style: AppTextStyles.subStrong,
                            ),
                            onChanged: _busy
                                ? null
                                : (v) => setState(
                                    () => _attach = v
                                        ? (options
                                                      .where(
                                                        (e) =>
                                                            e.id ==
                                                            widget.preferredId,
                                                      )
                                                      .firstOrNull ??
                                                  options.first)
                                              .id
                                        : null,
                                  ),
                          ),
                          if (_attach != null) ...[
                            DropdownButton<int>(
                              isExpanded: true,
                              value: _attach,
                              items: [
                                for (final item in options)
                                  DropdownMenuItem(
                                    value: item.id,
                                    child: Text(
                                      '${l10n.dayLabel(item.day)} · ${item.number}. ${item.label}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: _busy
                                  ? null
                                  : (v) => setState(() => _attach = v),
                            ),
                            Text(
                              l10n.cardLinkHint,
                              style: AppTextStyles.caption.copyWith(
                                color: colors.inkSub,
                              ),
                            ),
                          ],
                        ],
                        const SizedBox(height: AppSpacing.m),
                        SizedBox(height: height, child: _preview(colors)),
                        const SizedBox(height: AppSpacing.m),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (pages > 1)
              Row(
                children: [
                  IconButton(
                    tooltip: material.previousPageTooltip,
                    icon: const Icon(CupertinoIcons.chevron_left),
                    onPressed: !_busy && _index > 0
                        ? () => _open(_index - 1)
                        : null,
                  ),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${l10n.dayLabel(_page.day)}   ·   ${_index + 1} / $pages',
                        style: AppTextStyles.monoChip.copyWith(
                          color: colors.ink,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: material.nextPageTooltip,
                    icon: const Icon(CupertinoIcons.chevron_right),
                    onPressed: !_busy && _index < pages - 1
                        ? () => _open(_index + 1)
                        : null,
                  ),
                ],
              ),
            if (_shareFailed)
              Text(
                l10n.cardShareFailed,
                style: AppTextStyles.caption.copyWith(color: colors.danger),
              ),
            if (_prepared != null)
              LinearProgressIndicator(value: _prepared! / pages),
            Row(
              children: [
                if (pages > 1) ...[
                  Expanded(
                    child: Builder(
                      builder: (buttonContext) => WeakButton(
                        label: l10n.cardSharePage,
                        onPressed: _busy || _card == null
                            ? null
                            : () => _share(buttonContext),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s),
                ],
                Expanded(
                  child: Builder(
                    builder: (buttonContext) => PrimaryButton(
                      label: pages > 1
                          ? l10n.cardSendAll(pages)
                          : l10n.cardSharePage,
                      icon: CupertinoIcons.share,
                      isLoading: _sharing,
                      onPressed: _card == null
                          ? null
                          : () => _share(buttonContext, all: pages > 1),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _preview(AppColors colors) {
    final l10n = widget.l10n;
    if (_renderFailed) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            l10n.cardRenderFailed,
            style: AppTextStyles.body.copyWith(color: colors.inkSub),
          ),
          const SizedBox(height: AppSpacing.m),
          WeakButton(label: l10n.retry, onPressed: () => _open(_index)),
        ],
      );
    }
    final card = _card;
    if (card == null) return const Center(child: CupertinoActivityIndicator());
    return Semantics(
      image: true,
      label: [
        _page.title,
        l10n.dayLabel(_page.day),
        if (_page.date case final date?) formatFullDate(date, l10n.localeName),
        for (final stop in _page.stops)
          [
            l10n.placeLabel(stop.number),
            if (stop.time != null) stop.time,
            stop.name,
          ].join(' '),
      ].join('\n'),
      child: InteractiveViewer(
        key: ValueKey(_index),
        minScale: 1,
        child: RawImage(image: card.image, fit: BoxFit.contain),
      ),
    );
  }
}
