import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/planning_store.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 도시에 대한 검색어나 붙여넣기 원문을 받지 않는다. 선택을 확정한 직후부터
/// 순서대로 기록하고, 여행을 생성하기 전에 대기 중인 쓰기를 마친다.
class DraftWriter {
  DraftWriter(this.store);
  final PlanningStore? store;
  Future<void> _tail = Future.value();
  Future<void> get flush => _tail;
  int _version = 0;
  void update(TripDraft draft, ValueChanged<bool> status) {
    final storage = store;
    if (storage == null || !draft.meaningful) return;
    final version = ++_version;
    _tail = _tail.then((_) async {
      if (version != _version) return;
      var ok = true;
      try {
        await storage.write(draft);
      } catch (_) {
        ok = false;
      }
      if (version == _version) status(ok);
    });
  }
}

class TripDrafts extends StatefulWidget {
  const TripDrafts({super.key, required this.store, required this.onRestore});
  final PlanningStore store;
  final ValueChanged<TripDraft> onRestore;
  @override
  State<TripDrafts> createState() => _TripDraftsState();
}

class _TripDraftsState extends State<TripDrafts> {
  List<TripDraft> _drafts = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await widget.store.drafts(includeUnreadable: true);
      if (mounted) setState(() => _drafts = list);
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          AppLocalizations.of(context).draftFailed,
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_drafts.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return Material(
      color: Colors.transparent,
      child: ListTile(
        key: const ValueKey('drafts-open'),
        contentPadding: EdgeInsets.zero,
        leading: const Icon(CupertinoIcons.doc_text),
        title: Text(
          l.draftContinue(_drafts.length),
          style: AppTextStyles.headline,
        ),
        subtitle: Text(
          _drafts.first.unreadable ? l.draftUnreadable : _drafts.first.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(CupertinoIcons.chevron_forward, size: 16),
        onTap: () async {
          final chosen = await showModalBottomSheet<TripDraft>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: Colors.transparent,
            builder: (ctx) => BotSheetFrame(
              child: StatefulBuilder(
                builder: (ctx, refresh) => ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(AppSpacing.screen),
                  children: [
                    Text(
                      l.draftContinue(_drafts.length),
                      style: AppTextStyles.title,
                    ),
                    const SizedBox(height: AppSpacing.s),
                    for (final draft in _drafts)
                      ListTile(
                        key: ValueKey(draft.key),
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          draft.unreadable
                              ? l.draftUnreadable
                              : draft.name.trim().isNotEmpty
                              ? draft.name
                              : draft.destination?.title ?? l.draftUntitled,
                        ),
                        subtitle: Text(
                          draft.unreadable
                              ? l.draftUnavailable
                              : l.draftSummary(
                                  draft.days,
                                  draft.course?.stops.length ?? 0,
                                ),
                        ),
                        onTap: draft.unreadable
                            ? null
                            : () => Navigator.pop(ctx, draft),
                        trailing: IconButton(
                          tooltip: l.draftRemove,
                          icon: const Icon(CupertinoIcons.trash, size: 18),
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: ctx,
                              builder: (dialog) => AlertDialog(
                                title: Text(l.draftRemoveCheck),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialog, false),
                                    child: Text(l.cancel),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialog, true),
                                    child: Text(l.draftRemove),
                                  ),
                                ],
                              ),
                            );
                            if (ok != true || !ctx.mounted) return;
                            try {
                              await widget.store.discard(draft.key);
                              if (!ctx.mounted || !mounted) return;
                              setState(() => _drafts.remove(draft));
                              if (_drafts.isEmpty) {
                                Navigator.pop(ctx);
                              } else {
                                refresh(() {});
                              }
                            } catch (_) {
                              if (ctx.mounted) {
                                showAppSnackBar(
                                  ctx,
                                  l.errorOccurred,
                                  isError: true,
                                );
                              }
                            }
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
          if (chosen != null && mounted) widget.onRestore(chosen);
        },
      ),
    );
  }
}
