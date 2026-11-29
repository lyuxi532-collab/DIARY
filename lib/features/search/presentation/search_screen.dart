import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di.dart';
import '../../../core/design_system/icons.dart';
import '../../../core/design_system/radius.dart';
import '../../../core/design_system/spacing.dart';
import '../../../core/design_system/theme.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/utils/local_date.dart';
import '../../../core/utils/text_norm.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../journal/domain/journal_entry.dart';
import '../../journal/domain/journal_tag.dart';
import '../../journal/domain/search_filter.dart';
import '../../journal/presentation/providers/journal_providers.dart';
import '../../journal/presentation/widgets/entry_actions.dart';
import '../../journal/presentation/widgets/entry_tiles.dart';
import '../../journal/presentation/widgets/tag_picker_sheet.dart';
import '../../today/presentation/today_screen.dart';
import '../../today/presentation/widgets/on_this_day_row.dart';

enum SearchStatus { idle, typing, results, empty, failed }

@immutable
class SearchState {
  const SearchState({
    this.query = '',
    this.status = SearchStatus.idle,
    this.terms = const <String>[],
    this.results = const <JournalEntry>[],
    this.filter = SearchFilter.all,
    this.tag,
    this.failure,
  });

  final String query;
  final SearchStatus status;
  final List<String> terms;
  final List<JournalEntry> results;
  final SearchFilter filter;
  final JournalTag? tag;
  final Failure? failure;

  SearchState copyWith({
    String? query,
    SearchStatus? status,
    List<String>? terms,
    List<JournalEntry>? results,
    SearchFilter? filter,
    JournalTag? tag,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return SearchState(
      query: query ?? this.query,
      status: status ?? this.status,
      terms: terms ?? this.terms,
      results: results ?? this.results,
      filter: filter ?? this.filter,
      tag: tag ?? this.tag,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

/// Debounced search over the normalized column. Every result set comes from the
/// repository, never from a widget-level filter.
class SearchNotifier extends Notifier<SearchState> {
  Timer? _debounce;
  StreamSubscription<void>? _changes;
  int _requestId = 0;

  @override
  SearchState build() {
    final repository = ref.watch(journalRepositoryProvider);
    _changes = repository.watchChanges().listen((_) {
      final query = state.query.trim();
      if (query.isEmpty) {
        return;
      }
      final requestId = ++_requestId;
      state = state.copyWith(status: SearchStatus.typing, clearFailure: true);
      unawaited(_run(query, requestId));
    });
    ref.onDispose(() {
      _debounce?.cancel();
      _changes?.cancel();
    });
    return const SearchState();
  }

  void updateQuery(String query) {
    _debounce?.cancel();
    final requestId = ++_requestId;
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      state = SearchState(query: query, filter: state.filter, tag: state.tag);
      return;
    }
    state = state.copyWith(
      query: query,
      status: SearchStatus.typing,
      clearFailure: true,
    );
    _debounce = Timer(const Duration(milliseconds: 250), () {
      unawaited(_run(trimmed, requestId));
    });
  }

  /// Switches the narrowing filter and re-runs the current query immediately.
  void setFilter(SearchFilter filter) {
    if (state.filter == filter) {
      return;
    }
    final requestId = ++_requestId;
    state = state.copyWith(filter: filter);
    final trimmed = state.query.trim();
    if (trimmed.isNotEmpty) {
      unawaited(_run(trimmed, requestId));
    }
  }

  void setTag(JournalTag? tag) {
    final requestId = ++_requestId;
    state = SearchState(query: state.query, filter: state.filter, tag: tag);
    final trimmed = state.query.trim();
    if (trimmed.isNotEmpty) {
      unawaited(_run(trimmed, requestId));
    }
  }

  Future<void> _run(String query, int requestId) async {
    final filter = state.filter;
    final tag = state.tag;
    final result = await ref
        .read(journalRepositoryProvider)
        .search(query, filter: filter, tagId: tag?.id);
    if (requestId != _requestId) {
      return;
    }
    switch (result) {
      case Ok(:final value):
        state = SearchState(
          query: query,
          filter: filter,
          tag: tag,
          terms: searchTerms(query),
          results: value,
          status: value.isEmpty ? SearchStatus.empty : SearchStatus.results,
        );
      case Err(:final failure):
        state = state.copyWith(status: SearchStatus.failed, failure: failure);
    }
  }

  void clear() {
    _debounce?.cancel();
    _requestId++;
    state = const SearchState();
  }
}

final searchProvider = NotifierProvider<SearchNotifier, SearchState>(
  SearchNotifier.new,
);

/// Search (PRD §6.6): debounced input, explicit idle / results / empty / error.
///
/// The idle surface is never blank — it leads with 往年的今天 and the last few
/// entries, so opening search already shows something to land on.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller;
  final FocusNode _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(searchProvider).query);
  }

  @override
  void dispose() {
    _controller.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchProvider);
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;
    final hasQuery = state.query.trim().isNotEmpty;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            0,
            AppSpacing.pageInset,
            AppSpacing.s6,
          ),
          children: [
            Row(
              children: [
                AppIconButton(
                  icon: AppIcons.back,
                  semanticLabel: l10n.actionBack,
                  onPressed: () => context.pop(),
                ),
                const SizedBox(width: AppSpacing.s2),
                Expanded(
                  child: AppExpandableSearch(
                    controller: _controller,
                    focusNode: _searchFocus,
                    hintText: l10n.searchHint,
                    searchLabel: l10n.searchHint,
                    clearLabel: l10n.actionClear,
                    onChanged: (value) {
                      if (value.isEmpty) {
                        ref.read(searchProvider.notifier).clear();
                      } else {
                        ref.read(searchProvider.notifier).updateQuery(value);
                      }
                    },
                    onSubmitted: (_) => _searchFocus.unfocus(),
                  ),
                ),
              ],
            ),
            if (hasQuery) ...[
              const SizedBox(height: AppSpacing.s3),
              _FilterRow(
                selected: state.filter,
                tag: state.tag,
                onSelect: ref.read(searchProvider.notifier).setFilter,
                onTag: ref.read(searchProvider.notifier).setTag,
              ),
            ],
            const SizedBox(height: AppSpacing.s3),
            if (state.status == SearchStatus.results)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s1),
                child: Text(
                  l10n.searchResults(state.results.length),
                  style: text.caption.copyWith(color: palette.textMuted),
                ),
              ),
            _buildBody(context, state),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, SearchState state) {
    final l10n = context.l10n;
    switch (state.status) {
      case SearchStatus.idle:
        return const _SearchIdle();
      case SearchStatus.typing:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.s6),
          child: Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 1.5),
            ),
          ),
        );
      case SearchStatus.empty:
        return _NoResults(
          query: state.query.trim(),
          onClear: () {
            _controller.clear();
            ref.read(searchProvider.notifier).clear();
          },
        );
      case SearchStatus.failed:
        return AppErrorState(
          title: l10n.searchFailedTitle,
          body: l10n.errorPersist,
          retryLabel: l10n.actionRetry,
          onRetry: () =>
              ref.read(searchProvider.notifier).updateQuery(state.query),
        );
      case SearchStatus.results:
        return _SearchResults(state: state);
    }
  }
}

class _SearchResults extends ConsumerWidget {
  const _SearchResults({required this.state});

  final SearchState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final text = context.text;
    final labels = DateLabels.of(context);

    final groups = <LocalDate, List<JournalEntry>>{};
    for (final entry in state.results) {
      groups.putIfAbsent(entry.localDate, () => <JournalEntry>[]).add(entry);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.s3,
              bottom: AppSpacing.s1,
            ),
            child: Text(
              labels.monthDayWithWeekday(group.key.toDateTime(), context),
              style: text.caption.copyWith(
                color: palette.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          for (final entry in group.value)
            EntryRowTile(
              entry: entry,
              showDate: false,
              highlightTerms: state.terms,
              onTap: () => context.push('/entry/${entry.id}'),
              onLongPress: (position) =>
                  showEntryActions(context, ref, entry, position: position),
            ),
        ],
      ],
    );
  }
}

class _FilterRow extends ConsumerWidget {
  const _FilterRow({
    required this.selected,
    required this.onSelect,
    required this.tag,
    required this.onTag,
  });

  final SearchFilter selected;
  final ValueChanged<SearchFilter> onSelect;
  final JournalTag? tag;
  final ValueChanged<JournalTag?> onTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Wrap(
      spacing: AppSpacing.s2,
      runSpacing: AppSpacing.s2,
      children: [
        _FilterChip(
          label: l10n.searchFilterAll,
          selected: selected == SearchFilter.all,
          onTap: () => onSelect(SearchFilter.all),
        ),
        _FilterChip(
          label: l10n.searchFilterImages,
          selected: selected == SearchFilter.withImages,
          onTap: () => onSelect(SearchFilter.withImages),
        ),
        _FilterChip(
          label: l10n.searchFilterComments,
          selected: selected == SearchFilter.withComments,
          onTap: () => onSelect(SearchFilter.withComments),
        ),
        _FilterChip(
          label: tag == null ? l10n.tagsFilterTitle : '# ${tag!.name}',
          selected: tag != null,
          onTap: () async {
            final picked = await pickTagFilter(context, ref);
            if (context.mounted) {
              onTag(picked);
            }
          },
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.all8,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
          decoration: BoxDecoration(
            color: selected ? palette.accent : palette.bgSurface,
            borderRadius: AppRadius.all8,
            border: Border.all(
              color: selected ? palette.accent : palette.border,
            ),
          ),
          child: Text(
            label,
            style: context.text.caption.copyWith(
              color: selected ? palette.onAccent : palette.textSecondary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults({required this.query, required this.onClear});

  final String query;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.searchNotFoundTitle(query),
            style: text.section.copyWith(color: palette.textPrimary),
          ),
          const SizedBox(height: AppSpacing.s2),
          Text(
            l10n.searchNotFoundHint,
            style: text.small.copyWith(color: palette.textMuted),
          ),
          const SizedBox(height: AppSpacing.s4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              label: l10n.actionClear,
              variant: AppButtonVariant.ghost,
              onPressed: onClear,
            ),
          ),
        ],
      ),
    );
  }
}

/// The idle search surface is never blank: it leads with "往年的今天" and the
/// few things you wrote most recently, plus a couple of writing prompts.
class _SearchIdle extends ConsumerWidget {
  const _SearchIdle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;
    final today = ref.watch(todayProvider);
    final recent =
        ref.watch(recentEntriesProvider).value ?? const <JournalEntry>[];
    final shown = recent.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OnThisDayRow(today: today),
        if (shown.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s4),
          Text(
            l10n.searchRecent,
            style: text.caption.copyWith(
              color: palette.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.s1),
          for (final entry in shown)
            EntryRowTile(
              entry: entry,
              onTap: () => context.push('/entry/${entry.id}'),
              onLongPress: (position) =>
                  showEntryActions(context, ref, entry, position: position),
            ),
        ],
        const SizedBox(height: AppSpacing.s4),
        Text(
          l10n.searchPrompts,
          style: text.caption.copyWith(
            color: palette.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.s2),
        Wrap(
          spacing: AppSpacing.s2,
          runSpacing: AppSpacing.s2,
          children: [
            _PromptChip(
              label: l10n.searchPrompt1,
              onTap: () => createEntry(context, ref),
            ),
            _PromptChip(
              label: l10n.searchPrompt2,
              onTap: () => createEntry(context, ref),
            ),
          ],
        ),
      ],
    );
  }
}

class _PromptChip extends StatelessWidget {
  const _PromptChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.all8,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
          decoration: BoxDecoration(
            color: palette.bgSurface,
            borderRadius: AppRadius.all8,
            border: Border.all(color: palette.border),
          ),
          child: Text(
            label,
            style: context.text.caption.copyWith(color: palette.textSecondary),
          ),
        ),
      ),
    );
  }
}
