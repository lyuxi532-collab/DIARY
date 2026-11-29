import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design_system/breakpoints.dart';
import '../../../core/design_system/icons.dart';
import '../../../core/design_system/quill_styles.dart';
import '../../../core/design_system/radius.dart';
import '../../../core/design_system/spacing.dart';
import '../../../core/design_system/theme.dart';
import '../../../core/utils/date_labels.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/page_chrome.dart';
import '../../../shared/widgets/press_feedback.dart';
import '../../journal/domain/journal_entry.dart';
import '../../journal/presentation/providers/journal_providers.dart';
import '../../journal/presentation/widgets/embed_builders.dart';
import '../../journal/presentation/widgets/entry_actions.dart';
import '../../journal/presentation/widgets/entry_comments.dart';
import '../../journal/presentation/widgets/entry_extras_sheet.dart';

/// Reader (PRD §6.3): reading is separate from editing — opening an entry never
/// puts a cursor in the text.
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({required this.entryId, super.key});

  final String entryId;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  QuillController? _controller;
  String? _loadedDelta;
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final GlobalKey _moreKey = GlobalKey();
  final GlobalKey<EditorState> _editorKey = GlobalKey<EditorState>();
  final GlobalKey _titleKey = GlobalKey();
  bool _searchOpen = false;
  String _title = '';
  int _titleMatchCount = 0;
  List<int> _matches = [];
  int _matchIndex = 0;

  int get _matchCount => _titleMatchCount + _matches.length;

  @override
  void dispose() {
    _controller?.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _updateSearch() {
    final controller = _controller;
    final query = _searchController.text.trim();
    final matches = <int>[];
    var titleMatches = 0;
    if (query.isNotEmpty) {
      titleMatches = _countMatches(_title, query);
      if (controller != null) {
        final text = controller.document.toPlainText();
        var from = 0;
        while (from <= text.length - query.length) {
          final index = text.toLowerCase().indexOf(query.toLowerCase(), from);
          if (index < 0) {
            break;
          }
          matches.add(index);
          from = index + query.length;
        }
      }
    }
    setState(() {
      _titleMatchCount = titleMatches;
      _matches = matches;
      _matchIndex = _matchCount == 0 ? 0 : _matchIndex % _matchCount;
    });
    _revealMatch();
  }

  int _countMatches(String text, String query) {
    if (text.isEmpty || query.isEmpty) {
      return 0;
    }
    final source = text.toLowerCase();
    final term = query.toLowerCase();
    var count = 0;
    var from = 0;
    while (from <= source.length - term.length) {
      final index = source.indexOf(term, from);
      if (index < 0) {
        break;
      }
      count++;
      from = index + term.length;
    }
    return count;
  }

  void _revealMatch() {
    if (_matchCount == 0) {
      return;
    }
    if (_matchIndex < _titleMatchCount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final context = _titleKey.currentContext;
        if (context == null) {
          return;
        }
        Scrollable.ensureVisible(
          context,
          duration: AppMotion.resolve(context, AppMotion.base),
          curve: AppMotion.enter,
        );
      });
      return;
    }
    final query = _searchController.text.trim();
    final start = _matches[_matchIndex - _titleMatchCount];
    final controller = _controller;
    if (controller == null) {
      return;
    }
    controller.updateSelection(
      TextSelection(baseOffset: start, extentOffset: start + query.length),
      ChangeSource.local,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = _editorKey.currentState;
      if (state == null || !_scrollController.hasClients) {
        return;
      }
      final rect = state.renderEditor.getLocalRectForCaret(
        TextPosition(offset: start),
      );
      final target = (_scrollController.offset + rect.top - 160).clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      );
      _scrollController.animateTo(
        target,
        duration: AppMotion.resolve(context, AppMotion.base),
        curve: AppMotion.enter,
      );
    });
  }

  void _stepMatch(int direction) {
    if (_matchCount == 0) {
      return;
    }
    setState(() {
      _matchIndex =
          (_matchIndex + direction + _matchCount) % _matchCount;
    });
    _revealMatch();
  }

  void _openSearch() {
    setState(() => _searchOpen = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  void _closeSearch() {
    _searchController.clear();
    _searchFocus.unfocus();
    _titleMatchCount = 0;
    _matches = const [];
    _matchIndex = 0;
    _controller?.updateSelection(
      const TextSelection.collapsed(offset: 0),
      ChangeSource.local,
    );
    setState(() => _searchOpen = false);
  }

  QuillController _controllerFor(JournalEntry entry) {
    final existing = _controller;
    if (existing != null && _loadedDelta == entry.contentDelta) {
      return existing;
    }
    existing?.dispose();
    final document = parseDelta(entry.contentDelta);
    final controller = QuillController(
      document: document,
      selection: const TextSelection.collapsed(offset: 0),
      readOnly: true,
    );
    _controller = controller;
    _loadedDelta = entry.contentDelta;
    return controller;
  }

  @override
  Widget build(BuildContext context) {
    final entryAsync = ref.watch(entryByIdProvider(widget.entryId));
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;
    final width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: AppIcons.previous,
          semanticLabel: l10n.actionBack,
          onPressed: () => context.pop(),
        ),
        leadingWidth: 56,
        titleSpacing: 0,
        title: entryAsync.value == null
            ? null
            : Text(
                '${l10n.charCount(entryAsync.value!.characterCount)}  '
                '${DateLabels.of(context).minuteStamp(entryAsync.value!.createdAt.toLocal())}',
                style: text.caption.copyWith(color: palette.textSecondary),
              ),
        actions: [
          AppIconButton(
            key: const ValueKey('reader-search-button'),
            icon: AppIcons.search,
            semanticLabel: l10n.actionSearchEntry,
            selected: _searchOpen,
            onPressed: _searchOpen ? _closeSearch : _openSearch,
          ),
          AppIconButton(
            key: _moreKey,
            icon: AppIcons.moreVertical,
            semanticLabel: l10n.editorMore,
            onPressed: () => _showMore(context, entryAsync.value),
          ),
          const SizedBox(width: AppSpacing.s2),
        ],
      ),
      body: entryAsync.when(
        loading: () => const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 1.5),
          ),
        ),
        error: (error, stack) => AppErrorState(
          title: l10n.errorUnknown,
          body: l10n.errorPersist,
          retryLabel: l10n.actionRetry,
          onRetry: () => ref.invalidate(entryByIdProvider(widget.entryId)),
        ),
        data: (entry) {
          if (entry == null || entry.deletedAt != null) {
            return AppEmptyState(
              title: l10n.errorNotFound,
              actionLabel: l10n.actionBack,
              onAction: () => context.pop(),
            );
          }
          final controller = _controllerFor(entry);
          _title = entry.title ?? '';
          final labels = DateLabels.of(context);
          final tags = ref.watch(entryTagsProvider(entry.id)).value ?? const [];
          final related =
              ref.watch(relatedEntriesProvider(entry.id)).value ?? const [];
          final properties =
              ref.watch(entryPropertiesProvider(entry.id)).value ?? const [];
          final createdAt = entry.createdAt.toLocal();
          return Stack(
            children: [
              SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  width > AppBreakpointNumber.reading
                      ? 0
                      : AppSpacing.pageInset,
                  AppSpacing.s1,
                  width > AppBreakpointNumber.reading
                      ? 0
                      : AppSpacing.pageInset,
                  112,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSpacing.readingMaxWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (entry.hasTitle)
                          Text(
                            entry.title!,
                            key: _titleKey,
                            // 篇题 wears the serif content voice too (§3).
                            style: text.readerBody.copyWith(
                              fontSize: (text.readerBody.fontSize ?? 17) * 1.45,
                              height: 1.45,
                              fontWeight: FontWeight.w600,
                              color: palette.textPrimary,
                            ),
                          ),
                        const SizedBox(height: AppSpacing.s3),
                        Wrap(
                          spacing: AppSpacing.s3,
                          runSpacing: AppSpacing.s1,
                          children: [
                            Text(
                              labels.monthDayWithWeekday(
                                entry.localDate.toDateTime(),
                                context,
                              ),
                              style: text.caption.copyWith(
                                color: palette.textSecondary,
                              ),
                            ),
                            Text(
                              l10n.charCount(entry.characterCount),
                              style: text.caption.copyWith(
                                color: palette.textSecondary,
                              ),
                            ),
                            Text(
                              l10n.readerUpdatedAt(
                                labels.minuteStamp(entry.updatedAt.toLocal()),
                              ),
                              style: text.caption.copyWith(
                                color: palette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        if (related.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.s3),
                          Text(
                            l10n.actionRelations,
                            style: text.caption.copyWith(
                              color: palette.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s1),
                          for (final item in related)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                AppIcons.link,
                                color: palette.textSecondary,
                              ),
                              title: Text(
                                item.hasTitle ? item.title! : l10n.untitled,
                                style: text.small.copyWith(
                                  color: palette.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                item.preview,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.caption.copyWith(
                                  color: palette.textMuted,
                                ),
                              ),
                              onTap: () => context.push('/entry/${item.id}'),
                            ),
                        ],
                        if (properties.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.s3),
                          Text(
                            l10n.actionProperties,
                            style: text.caption.copyWith(
                              color: palette.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s1),
                          for (final property in properties)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Text(
                                '${property.key}  ·  ${property.value}',
                                style: text.small.copyWith(
                                  color: palette.textSecondary,
                                ),
                              ),
                            ),
                        ],
                        const AppRule(
                          padding: EdgeInsets.only(top: AppSpacing.s3),
                        ),
                        if (tags.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.s2),
                          Wrap(
                            spacing: AppSpacing.s2,
                            runSpacing: AppSpacing.s1,
                            children: tags
                                .map(
                                  (tag) => ActionChip(
                                    avatar: Icon(
                                      AppIcons.tag,
                                      size: 15,
                                      color: palette.textSecondary,
                                    ),
                                    label: Text(tag.name),
                                    labelStyle: text.caption.copyWith(
                                      color: palette.textSecondary,
                                    ),
                                    side: BorderSide(
                                      color: palette.border,
                                      width: AppStroke.hairline,
                                    ),
                                    backgroundColor: palette.bgSurface,
                                    onPressed: () =>
                                        context.push('/tag/${tag.id}'),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: AppSpacing.s3),
                        ],
                        const SizedBox(height: AppSpacing.s4),
                        if (entry.preview.isEmpty)
                          Text(
                            l10n.readerEmptyBody,
                            style: text.body.copyWith(
                              color: palette.textSecondary,
                            ),
                          )
                        else
                          QuillEditor(
                            key: _editorKey,
                            controller: controller,
                            focusNode: _focusNode,
                            scrollController: _scrollController,
                            config: QuillEditorConfig(
                              customStyles: buildQuillStyles(
                                context,
                                reader: true,
                              ),
                              embedBuilders: journalEmbedBuilders(),
                              padding: EdgeInsets.zero,
                              expands: false,
                              scrollable: false,
                              autoFocus: false,
                              showCursor: false,
                              enableInteractiveSelection: true,
                              onLaunchUrl: (url) async {
                                final uri = Uri.tryParse(url);
                                if (uri != null && await canLaunchUrl(uri)) {
                                  await launchUrl(
                                    uri,
                                    mode: LaunchMode.externalApplication,
                                  );
                                }
                              },
                              placeholder: '',
                            ),
                          ),
                        const SizedBox(height: AppSpacing.s5),
                        Text(
                          l10n.readerCreatedAt(labels.minuteStamp(createdAt)),
                          style: text.caption.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_searchOpen)
                Positioned(
                  top: AppSpacing.s2,
                  left: AppSpacing.pageInset,
                  right: AppSpacing.pageInset,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: _ReaderSearchPanel(
                        controller: _searchController,
                        focusNode: _searchFocus,
                        matchCount: _matchCount,
                        matchIndex: _matchIndex,
                        onChanged: (_) => _updateSearch(),
                        onPrevious: () => _stepMatch(-1),
                        onNext: () => _stepMatch(1),
                        onClose: _closeSearch,
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.s4,
                child: Center(
                  child: ReaderActionBar(
                    onEdit: () => context.push('/entry/${widget.entryId}/edit'),
                    onRelations: () => showRelationsSheet(context, entry.id),
                    onComments: () => showEntryComments(context, entry.id),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showMore(BuildContext context, JournalEntry? entry) async {
    if (entry == null) {
      return;
    }
    final render = _moreKey.currentContext?.findRenderObject();
    final anchor = render is RenderBox
        ? render.localToGlobal(
            Offset(render.size.width - 232, render.size.height),
          )
        : null;
    await showEntryActions(context, ref, entry, position: anchor, reader: true);
  }
}

abstract final class AppBreakpointNumber {
  static const double reading = 720;
}

/// Parses a stored Delta, falling back to an empty document on corrupt data so
/// one bad entry can never make the screen unusable.
Document parseDelta(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return Document.fromJson(decoded);
    }
  } catch (_) {
    // fall through to an empty document
  }
  return Document();
}

class _ReaderSearchPanel extends StatelessWidget {
  const _ReaderSearchPanel({
    required this.controller,
    required this.focusNode,
    required this.matchCount,
    required this.matchIndex,
    required this.onChanged,
    required this.onPrevious,
    required this.onNext,
    required this.onClose,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final int matchCount;
  final int matchIndex;
  final ValueChanged<String> onChanged;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final l10n = context.l10n;
    return Material(
      color: palette.bgSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.all12,
        side: BorderSide(color: palette.border, width: AppStroke.hairline),
      ),
      child: Padding(
        key: const ValueKey('reader-search-panel'),
        padding: const EdgeInsets.all(AppSpacing.s1),
        child: Row(
          children: [
            const SizedBox(width: AppSpacing.s2),
            Icon(AppIcons.search, size: 20, color: palette.textSecondary),
            const SizedBox(width: AppSpacing.s2),
            Expanded(
              child: TextField(
                key: const ValueKey('reader-search-input'),
                controller: controller,
                focusNode: focusNode,
                autofocus: true,
                onChanged: onChanged,
                style: text.small,
                decoration: InputDecoration(
                  hintText: l10n.entrySearchHint,
                  hintStyle: text.small.copyWith(color: palette.textFaint),
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
            SizedBox(
              width: 40,
              child: Text(
                matchCount == 0 ? '0/0' : '${matchIndex + 1}/$matchCount',
                textAlign: TextAlign.center,
                style: text.caption.copyWith(color: palette.textSecondary),
              ),
            ),
            _SearchStep(
              key: const ValueKey('reader-search-previous'),
              icon: AppIcons.arrowUp,
              label: l10n.searchPrevious,
              enabled: matchCount > 0,
              onPressed: onPrevious,
            ),
            _SearchStep(
              key: const ValueKey('reader-search-next'),
              icon: AppIcons.arrowDown,
              label: l10n.searchNext,
              enabled: matchCount > 0,
              onPressed: onNext,
            ),
            _SearchStep(
              key: const ValueKey('reader-search-close'),
              icon: AppIcons.close,
              label: l10n.actionClose,
              enabled: true,
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchStep extends StatelessWidget {
  const _SearchStep({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      width: 36,
      height: 36,
      child: IconButton(
        padding: EdgeInsets.zero,
        tooltip: label,
        onPressed: enabled ? onPressed : null,
        icon: Icon(
          icon,
          size: 19,
          color: enabled ? palette.textSecondary : palette.textFaint,
        ),
      ),
    );
  }
}

class ReaderActionBar extends StatelessWidget {
  const ReaderActionBar({
    required this.onEdit,
    required this.onRelations,
    required this.onComments,
    super.key,
  });

  final VoidCallback onEdit;
  final VoidCallback onRelations;
  final VoidCallback onComments;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    return Container(
      width: 248,
      height: 56,
      decoration: BoxDecoration(
        color: palette.bgSurface,
        borderRadius: AppRadius.pill,
        border: Border.all(color: palette.border, width: AppStroke.hairline),
      ),
      child: Row(
        children: [
          _ReaderAction(
            key: const ValueKey('reader-action-edit'),
            icon: AppIcons.edit,
            label: l10n.actionEdit,
            onTap: onEdit,
          ),
          const _ReaderActionDivider(),
          _ReaderAction(
            key: const ValueKey('reader-action-relations'),
            icon: AppIcons.link,
            label: l10n.actionRelations,
            onTap: onRelations,
          ),
          const _ReaderActionDivider(),
          _ReaderAction(
            key: const ValueKey('reader-action-comments'),
            icon: AppIcons.comment,
            label: l10n.actionComments,
            onTap: onComments,
          ),
        ],
      ),
    );
  }
}

class _ReaderAction extends StatelessWidget {
  const _ReaderAction({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        child: PressFeedback(
          scale: 0.96,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Icon(icon, size: 22, color: context.palette.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _ReaderActionDivider extends StatelessWidget {
  const _ReaderActionDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppStroke.hairline,
      height: 20,
      color: context.palette.border,
    );
  }
}
