import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/design_system/quill_styles.dart';
import '../../../core/design_system/radius.dart';
import '../../../core/design_system/spacing.dart';
import '../../../core/design_system/theme.dart';
import '../../../core/design_system/icons.dart';
import '../../../core/di.dart';
import '../../settings/data/settings_repository.dart';
import '../../../core/errors/result.dart';
import '../../../core/utils/character_count.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/utils/local_date.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/dialogs.dart';
import '../../../shared/widgets/app_button.dart';
import '../../journal/domain/journal_entry.dart';
import '../../journal/presentation/image_preview_screen.dart';
import '../../journal/presentation/widgets/embed_builders.dart';
import '../../journal/presentation/widgets/entry_actions.dart';
import '../../journal/presentation/widgets/entry_extras_sheet.dart';
import '../../reader/presentation/reader_screen.dart';

enum EditorSaveState { saved, saving, failed }

/// Editor (PRD §6.2 / §8.7): Quill document, 700ms debounced autosave, draft
/// shadow row, explicit save status, and a flush on every exit path.
class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({required this.entryId, super.key});

  final String entryId;

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen>
    with WidgetsBindingObserver {
  late final TextEditingController _titleController;
  final FocusNode _editorFocus = FocusNode();
  final ValueNotifier<int> _charCount = ValueNotifier<int>(0);

  QuillController? _controller;
  ScrollController? _scrollController;
  LocalDate? _localDate;

  Timer? _debounce;
  StreamSubscription<DocChange>? _shortcutSub;
  bool _applyingShortcut = false;
  EditorSaveState _saveState = EditorSaveState.saved;
  bool _dirty = false;
  bool _saving = false;
  bool _loading = true;
  bool _loadFailed = false;
  bool _recoveryChecked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _titleController = TextEditingController();
    unawaited(_load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    unawaited(_shortcutSub?.cancel());
    _controller
      ?..removeListener(_onContentChanged)
      ..dispose();
    _scrollController?.dispose();
    _titleController.dispose();
    _editorFocus.dispose();
    _charCount.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      unawaited(_flush());
    }
  }

  Future<void> _load() async {
    final repository = ref.read(journalRepositoryProvider);
    final entry = await repository.findById(widget.entryId);
    if (!mounted) {
      return;
    }
    if (entry == null) {
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
      return;
    }
    final document = parseDelta(entry.contentDelta);
    final controller = QuillController(
      document: document,
      selection: const TextSelection.collapsed(offset: 0),
    )..addListener(_onContentChanged);
    _shortcutSub = controller.changes.listen(_onDocChange);
    _charCount.value = characterCountOf(document.toPlainText());
    setState(() {
      _localDate = entry.localDate;
      _titleController.text = entry.title ?? '';
      _controller = controller;
      _scrollController = ScrollController();
      _loading = false;
    });
    await _checkDraft(entry);
  }

  /// FR-027: only offer recovery when the shadow row actually differs.
  Future<void> _checkDraft(JournalEntry entry) async {
    if (_recoveryChecked) {
      return;
    }
    _recoveryChecked = true;
    final draft = await ref.read(journalRepositoryProvider).draftFor(entry.id);
    if (!mounted || draft == null || draft.contentDelta == entry.contentDelta) {
      return;
    }
    final l10n = context.l10n;
    final recover = await showConfirmDialog(
      context,
      title: l10n.draftFoundTitle,
      body: l10n.draftFoundBody,
      confirmLabel: l10n.draftRecover,
      cancelLabel: l10n.draftDiscard,
    );
    if (!mounted) {
      return;
    }
    if (recover) {
      final recovered = parseDelta(draft.contentDelta);
      final controller = _controller;
      if (controller == null) {
        return;
      }
      controller.document = recovered;
      if (draft.title != null) {
        _titleController.text = draft.title!;
      }
      _markDirty(immediate: true);
    } else {
      await ref.read(journalRepositoryProvider).discardDraft(entry.id);
    }
  }

  void _onContentChanged() {
    _charCount.value = characterCountOf(
      _controller?.document.toPlainText() ?? '',
    );
    _markDirty();
  }

  void _onDocChange(DocChange change) {
    if (_applyingShortcut || change.source != ChangeSource.local) {
      return;
    }
    final controller = _controller;
    final selection = controller?.selection;
    if (controller == null || selection == null || !selection.isCollapsed) {
      return;
    }
    final inserted = change.change.toJson();
    final typedSpace = inserted.any((operation) {
      final value = operation['insert'];
      return value is String && value.endsWith(' ');
    });
    if (!typedSpace) {
      return;
    }
    final offset = selection.start - 1;
    if (offset < 0) {
      return;
    }
    final query = controller.document.queryChild(offset);
    final line = query.node;
    if (line is! Line || line.documentOffset < 0) {
      return;
    }
    final lineStart = line.documentOffset;
    final prefix = controller.document
        .toPlainText()
        .substring(lineStart, selection.start);
    Attribute<Object?>? attribute;
    var markerLength = 0;
    if (prefix == '# ') {
      attribute = Attribute.h1;
      markerLength = 2;
    } else if (prefix == '## ') {
      attribute = Attribute.h2;
      markerLength = 3;
    } else if (prefix == '### ') {
      attribute = Attribute.h3;
      markerLength = 4;
    } else if (prefix == '- ' || prefix == '* ') {
      attribute = Attribute.ul;
      markerLength = 2;
    } else if (prefix == '1. ') {
      attribute = Attribute.ol;
      markerLength = 3;
    } else if (prefix == '> ') {
      attribute = Attribute.blockQuote;
      markerLength = 2;
    } else if (prefix == '[] ' || prefix == '[ ] ') {
      attribute = prefix == '[] '
          ? Attribute.checked
          : Attribute.unchecked;
      markerLength = prefix.length;
    } else if (prefix == '--- ') {
      markerLength = 4;
    }
    if (markerLength == 0) {
      return;
    }
    _applyingShortcut = true;
    if (prefix == '--- ') {
      controller.replaceText(
        lineStart,
        markerLength,
        journalDividerEmbed(),
        TextSelection.collapsed(offset: lineStart + 1),
      );
    } else {
      controller.replaceText(
        lineStart,
        markerLength,
        null,
        TextSelection.collapsed(offset: lineStart),
      );
      controller.formatText(
        lineStart,
        math.max(1, line.length - 1 - markerLength),
        attribute,
      );
    }
    _applyingShortcut = false;
  }

  void _insertDivider() {
    final controller = _controller;
    if (controller == null) {
      return;
    }
    final index = controller.selection.isValid
        ? controller.selection.baseOffset
        : controller.document.length - 1;
    controller.compose(
      Delta.fromJson([
        {'retain': index},
        journalDividerEmbed().toJson(),
        {'insert': '\n'},
      ]),
      TextSelection.collapsed(offset: index + 2),
      ChangeSource.local,
    );
  }

  Future<void> _insertLink() async {
    final controller = _controller;
    if (controller == null) {
      return;
    }
    final value = await _promptLink();
    if (value == null || !mounted) {
      return;
    }
    final selection = controller.selection;
    if (!selection.isValid || selection.isCollapsed) {
      final index = controller.document.length - 1;
      controller.replaceText(
        index,
        0,
        value,
        TextSelection.collapsed(offset: index + value.length),
      );
      controller.formatText(index, value.length, LinkAttribute(value));
    } else {
      controller.formatSelection(LinkAttribute(value));
    }
  }

  Future<String?> _promptLink() {
    final input = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final l10n = dialogContext.l10n;
        return AlertDialog(
          backgroundColor: dialogContext.palette.bgPrimary,
          title: Text(l10n.editorInsertLink),
          content: TextField(
            controller: input,
            autofocus: true,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(hintText: l10n.editorLinkHint),
            onSubmitted: (value) => Navigator.of(dialogContext).pop(value.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.actionCancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(input.text.trim()),
              child: Text(l10n.actionInsert),
            ),
          ],
        );
      },
    ).whenComplete(input.dispose);
  }

  Future<void> _manageImage(BuildContext context, EmbedContext embed) async {
    final value = embed.node.value;
    final attachmentId = value is BlockEmbed ? value.data as String : '';
    final controller = _controller;
    if (controller == null || attachmentId.isEmpty) {
      return;
    }
    final l10n = context.l10n;
    final action = await showAppSheet<String>(
      context,
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(AppIcons.zoom),
            title: Text(l10n.actionPreview),
            onTap: () => Navigator.of(sheetContext).pop('preview'),
          ),
          ListTile(
            leading: Icon(AppIcons.arrowUp),
            title: Text(l10n.actionMoveImageUp),
            onTap: () => Navigator.of(sheetContext).pop('up'),
          ),
          ListTile(
            leading: Icon(AppIcons.arrowDown),
            title: Text(l10n.actionMoveImageDown),
            onTap: () => Navigator.of(sheetContext).pop('down'),
          ),
          ListTile(
            leading: Icon(AppIcons.trash),
            title: Text(l10n.actionDeleteImage),
            onTap: () => Navigator.of(sheetContext).pop('delete'),
          ),
        ],
      ),
    );
    if (!mounted || action == null) {
      return;
    }
    if (action == 'preview') {
      await ImagePreviewScreen.open(context, attachmentId);
      return;
    }
    if (action == 'delete') {
      final confirmed = await showConfirmDialog(
        context,
        title: l10n.deleteImageTitle,
        body: l10n.deleteImageBody,
        confirmLabel: l10n.actionDelete,
        cancelLabel: l10n.actionCancel,
        destructive: true,
      );
      if (!confirmed || !mounted) {
        return;
      }
      final offset = embed.node.documentOffset;
      controller.replaceText(
        offset,
        1,
        null,
        TextSelection.collapsed(offset: offset),
      );
      await ref.read(journalRepositoryProvider).removeAttachment(attachmentId);
      return;
    }
    final moved = _moveImageLine(embed.node, action == 'up' ? -1 : 1);
    if (!moved) {
      showAppSnackBar(context, l10n.imageMoveBoundary);
    }
  }

  bool _moveImageLine(Embed node, int direction) {
    final controller = _controller;
    if (controller == null) {
      return false;
    }
    final line = controller.document.queryChild(node.documentOffset).node;
    if (line is! Line) {
      return false;
    }
    final neighbour = controller.document
        .queryChild((line.documentOffset + direction).clamp(0, controller.document.length - 1))
        .node;
    if (neighbour is! Line || neighbour.documentOffset == line.documentOffset) {
      return false;
    }
    final first = direction < 0 ? neighbour : line;
    final second = direction < 0 ? line : neighbour;
    final start = first.documentOffset;
    final total = first.length + second.length;
    final movedSelection = direction < 0
        ? second.documentOffset
        : second.documentOffset + second.length;
    controller.compose(
      Delta.fromJson([
        {'retain': start},
        {'delete': total},
        ...second.toDelta().toJson(),
        ...first.toDelta().toJson(),
      ]),
      TextSelection.collapsed(offset: movedSelection),
      ChangeSource.local,
    );
    return true;
  }

  Future<void> _showActions() async {
    await _flush();
    final entry = await ref.read(journalRepositoryProvider).findById(widget.entryId);
    if (!mounted || entry == null) {
      return;
    }
    await showEntryActions(
      context,
      ref,
      entry,
      onInsertTemplate: _insertTemplate,
    );
  }

  Future<void> _insertTemplate() async {
    final template = await pickTemplate(context, ref);
    final controller = _controller;
    if (template == null || controller == null || !mounted) {
      return;
    }
    final index = controller.document.length - 1;
    final decoded = jsonDecode(template.contentDelta);
    if (decoded is! List) {
      return;
    }
    final templateDelta = Delta.fromJson(decoded.cast<Map<String, Object?>>());
    final insertedLength = templateDelta.length.toInt() + (index > 0 ? 1 : 0);
    controller.compose(
      Delta.fromJson([
        {'retain': index},
        if (index > 0) {'insert': '\n'},
        ...decoded.cast<Map<String, Object?>>(),
      ]),
      TextSelection.collapsed(offset: index + insertedLength),
      ChangeSource.local,
    );
  }

  void _markDirty({bool immediate = false}) {
    _dirty = true;
    if (_saveState == EditorSaveState.saved) {
      setState(() => _saveState = EditorSaveState.saving);
    }
    _debounce?.cancel();
    final debounce = ref.read(currentSettingsProvider).autosaveDebounce;
    _debounce = Timer(immediate ? Duration.zero : debounce, () {
      unawaited(_save());
    });
  }

  /// Nothing typed, nothing to persist: an untouched editor is not an entry.
  bool get _isEmptyContent {
    final controller = _controller;
    return _titleController.text.trim().isEmpty &&
        (controller == null ||
            controller.document.toPlainText().trim().isEmpty);
  }

  Future<void> _save() async {
    final controller = _controller;
    if (controller == null || _saving) {
      return;
    }
    if (_isEmptyContent) {
      _dirty = false;
      if (mounted && _saveState != EditorSaveState.saved) {
        setState(() => _saveState = EditorSaveState.saved);
      }
      return;
    }
    final delta = jsonEncode(controller.document.toDelta().toJson());
    final plainText = controller.document.toPlainText();
    final title = _titleController.text.trim();
    _saving = true;
    if (mounted) {
      setState(() => _saveState = EditorSaveState.saving);
    }
    final result = await ref
        .read(journalRepositoryProvider)
        .save(
          id: widget.entryId,
          title: title,
          contentDelta: delta,
          plainText: plainText,
        );
    _saving = false;
    if (!mounted) {
      return;
    }
    switch (result) {
      case Ok():
        setState(() {
          _saveState = EditorSaveState.saved;
          _dirty = false;
        });
      case Err():
        setState(() => _saveState = EditorSaveState.failed);
    }
  }

  Future<void> _flush() async {
    _debounce?.cancel();
    if (!_dirty) {
      return;
    }
    await _save();
  }

  Future<void> _handleBack() async {
    final repository = ref.read(journalRepositoryProvider);
    if (_isEmptyContent) {
      _debounce?.cancel();
      await repository.purgeIfEmpty(widget.entryId);
    } else {
      await _flush();
      await repository.purgeIfEmpty(widget.entryId);
    }
    if (!mounted) {
      return;
    }
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    }
  }

  Future<void> _pickDate() async {
    final LocalDate current = _localDate ?? ref.read(todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: current.toDateTime(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
      helpText: context.l10n.editorDateMenu,
    );
    if (picked == null || !mounted) {
      return;
    }
    final date = LocalDate.fromDateTime(picked);
    final result = await ref
        .read(journalRepositoryProvider)
        .updateLocalDate(widget.entryId, date);
    if (!mounted) {
      return;
    }
    if (result.isOk) {
      setState(() => _localDate = date);
    } else {
      showAppSnackBar(context, context.l10n.errorPersist);
    }
  }

  Future<void> _insertImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 2400,
      imageQuality: 88,
    );
    if (picked == null || !mounted) {
      return;
    }
    final bytes = await picked.readAsBytes();
    final extension = picked.path.contains('.')
        ? picked.path.split('.').last
        : 'jpg';
    final result = await ref
        .read(journalRepositoryProvider)
        .attachImage(
          entryId: widget.entryId,
          bytes: bytes,
          extension: extension,
        );
    if (!mounted) {
      return;
    }
    switch (result) {
      case Ok(:final value):
        _insertEmbed(value.id);
      case Err():
        showAppSnackBar(context, context.l10n.errorAttachment);
    }
  }

  void _insertEmbed(String attachmentId) {
    final controller = _controller;
    if (controller == null) {
      return;
    }
    final document = controller.document;
    final selection = controller.selection;
    var index = selection.isValid ? selection.baseOffset : document.length - 1;
    index = index.clamp(0, document.length - 1);
    // Split the current line first so the image always owns a block of its own;
    // an expanded embed rendered mid-line has no sensible width.
    document.insert(index, '\n');
    document.insert(index + 1, journalImageEmbed(attachmentId));
    document.insert(index + 2, '\n');
    controller.updateSelection(
      TextSelection.collapsed(offset: index + 3),
      ChangeSource.local,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;
    final controller = _controller;

    if (_loading) {
      return const Scaffold(
        body: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 1.5),
          ),
        ),
      );
    }
    if (_loadFailed || controller == null) {
      return Scaffold(
        appBar: AppBar(
          leading: AppIconButton(
            icon: AppIcons.previous,
            semanticLabel: l10n.actionBack,
            onPressed: () => context.pop(),
          ),
        ),
        body: Center(
          child: Text(
            l10n.errorNotFound,
            style: text.body.copyWith(color: palette.textSecondary),
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }
        unawaited(_handleBack());
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Column(
            children: [
              _EditorHeader(
                localDate: _localDate ?? LocalDate.fromDateTime(DateTime.now()),
                saveState: _saveState,
                onBack: _handleBack,
                onPickDate: _pickDate,
                onMore: _showActions,
                onRetry: _save,
                onUndo: () => controller.undo(),
                charCount: _charCount,
              ),
              Expanded(
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageInset,
                    AppSpacing.s2,
                    AppSpacing.pageInset,
                    AppSpacing.s6,
                  ),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: AppSpacing.editorMaxWidth,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: _titleController,
                              onChanged: (_) => _markDirty(),
                              style: text.page.copyWith(
                                color: palette.textPrimary,
                              ),
                              maxLines: null,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                hintText: l10n.editorTitleHint,
                                hintStyle: text.page.copyWith(
                                  color: palette.textFaint,
                                  fontWeight: FontWeight.w400,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s2),
                            QuillEditor(
                              controller: controller,
                              focusNode: _editorFocus,
                              scrollController: _scrollController!,
                              config: QuillEditorConfig(
                                autoFocus: true,
                                expands: false,
                                padding: EdgeInsets.zero,
                                placeholder: l10n.editorBodyHint,
                                customStyles: buildQuillStyles(context),
                                embedBuilders: journalEmbedBuilders(
                                  onManage: _manageImage,
                                ),
                                scrollable: false,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _EditorToolbar(
                controller: controller,
                onInsertImage: _insertImage,
                onInsertDivider: _insertDivider,
                onInsertLink: _insertLink,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorHeader extends StatelessWidget {
  const _EditorHeader({
    required this.localDate,
    required this.saveState,
    required this.onBack,
    required this.onPickDate,
    required this.onMore,
    required this.onRetry,
    required this.onUndo,
    required this.charCount,
  });

  final LocalDate localDate;
  final EditorSaveState saveState;
  final Future<void> Function() onBack;
  final Future<void> Function() onPickDate;
  final Future<void> Function() onMore;
  final Future<void> Function() onRetry;
  final VoidCallback onUndo;
  final ValueListenable<int> charCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;
    final labels = DateLabels.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
      child: Row(
        children: [
          AppIconButton(
            icon: AppIcons.previous,
            semanticLabel: l10n.actionBack,
            onPressed: onBack,
          ),
          AppButton(
            label: labels.monthDayWithWeekday(localDate.toDateTime(), context),
            variant: AppButtonVariant.secondary,
            onPressed: onPickDate,
          ),
          const SizedBox(width: AppSpacing.s1),
          AppIconButton(
            icon: AppIcons.undo,
            semanticLabel: l10n.editorUndo,
            onPressed: onUndo,
          ),
          const Spacer(),
          _SaveIndicator(state: saveState, onRetry: onRetry),
          ValueListenableBuilder<int>(
            valueListenable: charCount,
            builder: (context, value, _) {
              return Padding(
                padding: const EdgeInsets.only(left: AppSpacing.s2),
                child: Text(
                  context.l10n.charCount(value),
                  style: text.caption.copyWith(color: palette.textSecondary),
                ),
              );
            },
          ),
          AppIconButton(
            icon: AppIcons.more,
            semanticLabel: l10n.editorMore,
            onPressed: onMore,
          ),
        ],
      ),
    );
  }
}

class _SaveIndicator extends StatelessWidget {
  const _SaveIndicator({required this.state, required this.onRetry});

  final EditorSaveState state;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;

    final (String label, IconData icon) = switch (state) {
      EditorSaveState.saved => (l10n.editorSaved, AppIcons.checkCircle),
      EditorSaveState.saving => (l10n.editorSaving, AppIcons.more),
      EditorSaveState.failed => (l10n.editorSaveFailed, AppIcons.alert),
    };

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: palette.textSecondary),
        const SizedBox(width: 4),
        Text(label, style: text.caption.copyWith(color: palette.textSecondary)),
      ],
    );

    return Semantics(
      label: label,
      child: InkWell(
        onTap: state == EditorSaveState.failed ? onRetry : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s2,
            vertical: AppSpacing.s2,
          ),
          child: content,
        ),
      ),
    );
  }
}

/// Custom toolbar: only the actions the design allows, all 44pt targets.
class _EditorToolbar extends StatefulWidget {
  const _EditorToolbar({
    required this.controller,
    required this.onInsertImage,
    required this.onInsertDivider,
    required this.onInsertLink,
  });

  final QuillController controller;
  final Future<void> Function() onInsertImage;
  final VoidCallback onInsertDivider;
  final Future<void> Function() onInsertLink;

  @override
  State<_EditorToolbar> createState() => _EditorToolbarState();
}

class _EditorToolbarState extends State<_EditorToolbar> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  bool _has(Attribute<Object?> attribute) {
    return widget.controller.getSelectionStyle().attributes.containsKey(
      attribute.key,
    );
  }

  void _format(Attribute<Object?> attribute) {
    widget.controller.formatSelection(attribute);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.bgPrimary,
        border: Border(
          top: BorderSide(color: palette.border, width: AppStroke.hairline),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
            child: Row(
              children: [
                AppIconButton(
                  icon: AppIcons.heading1,
                  semanticLabel: l10n.editorHeading1,
                  selected: _has(Attribute.h1),
                  onPressed: () => _format(Attribute.h1),
                ),
                AppIconButton(
                  icon: AppIcons.heading2,
                  semanticLabel: l10n.editorHeading2,
                  selected: _has(Attribute.h2),
                  onPressed: () => _format(Attribute.h2),
                ),
                AppIconButton(
                  icon: AppIcons.heading3,
                  semanticLabel: l10n.editorHeading3,
                  selected: _has(Attribute.h3),
                  onPressed: () => _format(Attribute.h3),
                ),
                AppIconButton(
                  icon: AppIcons.bold,
                  semanticLabel: l10n.editorBold,
                  selected: _has(Attribute.bold),
                  onPressed: () => _format(Attribute.bold),
                ),
                AppIconButton(
                  icon: AppIcons.italic,
                  semanticLabel: l10n.editorItalic,
                  selected: _has(Attribute.italic),
                  onPressed: () => _format(Attribute.italic),
                ),
                AppIconButton(
                  icon: AppIcons.underline,
                  semanticLabel: l10n.editorUnderline,
                  selected: _has(Attribute.underline),
                  onPressed: () => _format(Attribute.underline),
                ),
                AppIconButton(
                  icon: AppIcons.list,
                  semanticLabel: l10n.editorBulletList,
                  selected: _has(Attribute.ul),
                  onPressed: () => _format(Attribute.ul),
                ),
                AppIconButton(
                  icon: AppIcons.listOrdered,
                  semanticLabel: l10n.editorOrderedList,
                  selected: _has(Attribute.ol),
                  onPressed: () => _format(Attribute.ol),
                ),
                AppIconButton(
                  icon: AppIcons.quote,
                  semanticLabel: l10n.editorQuote,
                  selected: _has(Attribute.blockQuote),
                  onPressed: () => _format(Attribute.blockQuote),
                ),
                AppIconButton(
                  icon: AppIcons.checklist,
                  semanticLabel: l10n.editorChecklist,
                  selected: _has(Attribute.checked) || _has(Attribute.unchecked),
                  onPressed: () => _format(Attribute.unchecked),
                ),
                AppIconButton(
                  icon: AppIcons.divider,
                  semanticLabel: l10n.editorDivider,
                  onPressed: widget.onInsertDivider,
                ),
                AppIconButton(
                  icon: AppIcons.link,
                  semanticLabel: l10n.editorInsertLink,
                  selected: _has(Attribute.link),
                  onPressed: widget.onInsertLink,
                ),
                AppIconButton(
                  icon: AppIcons.image,
                  semanticLabel: l10n.editorInsertImage,
                  onPressed: widget.onInsertImage,
                ),
                AppIconButton(
                  icon: AppIcons.undo,
                  semanticLabel: l10n.editorUndo,
                  onPressed: widget.controller.undo,
                ),
                AppIconButton(
                  icon: AppIcons.redo,
                  semanticLabel: l10n.editorRedo,
                  onPressed: widget.controller.redo,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
