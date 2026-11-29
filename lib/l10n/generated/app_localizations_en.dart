// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'PageLog';

  @override
  String get appNameLatin => 'PageLog';

  @override
  String get navToday => 'Journal';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionRestore => 'Restore';

  @override
  String get actionRetry => 'Retry';

  @override
  String get actionClear => 'Clear';

  @override
  String get actionBack => 'Back';

  @override
  String get actionEdit => 'Edit';

  @override
  String entryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
    );
    return '$_temp0';
  }

  @override
  String charCount(int count) {
    return '$count chars';
  }

  @override
  String imageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count images',
      one: '1 image',
    );
    return '$_temp0';
  }

  @override
  String get untitled => 'Untitled';

  @override
  String get todayEmptyTitle => 'Nothing written today';

  @override
  String get todayNewEntry => 'Write today';

  @override
  String todayHeaderDay(int month, int day, String weekday) {
    return '$month/$day $weekday';
  }

  @override
  String get editorTitleHint => 'Title (optional)';

  @override
  String get editorBodyHint => 'Start writing…';

  @override
  String get editorSaving => 'Saving…';

  @override
  String get editorSaved => 'Saved';

  @override
  String get editorSaveFailed => 'Save failed';

  @override
  String get editorInsertImage => 'Insert image';

  @override
  String get editorBold => 'Bold';

  @override
  String get editorItalic => 'Italic';

  @override
  String get editorUnderline => 'Underline';

  @override
  String get editorBulletList => 'Bulleted list';

  @override
  String get editorOrderedList => 'Numbered list';

  @override
  String get editorQuote => 'Quote';

  @override
  String get editorUndo => 'Undo';

  @override
  String get editorRedo => 'Redo';

  @override
  String get editorMore => 'More';

  @override
  String get editorDateMenu => 'Entry date';

  @override
  String get draftFoundTitle => 'Unsaved content found';

  @override
  String get draftFoundBody =>
      'This entry had content that was never written last time. Restore it?';

  @override
  String get draftRecover => 'Restore';

  @override
  String get draftDiscard => 'Discard';

  @override
  String get deleteEntryTitle => 'Delete this entry?';

  @override
  String get deleteEntryBody =>
      'It moves to Recently deleted and can be restored for 30 days.';

  @override
  String readerCreatedAt(String time) {
    return 'Created $time';
  }

  @override
  String readerUpdatedAt(String time) {
    return 'Edited $time';
  }

  @override
  String get readerMissingImage => 'Image missing';

  @override
  String get readerEmptyBody => 'This entry has no body yet.';

  @override
  String get calendarWriteForDay => 'Write for this day';

  @override
  String get calendarNoEntries => 'No entries on this day';

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarPreviousMonth => 'Previous month';

  @override
  String get calendarNextMonth => 'Next month';

  @override
  String monthTitle(int year, int month) {
    return '$month/$year';
  }

  @override
  String get archiveTitle => 'Timeline';

  @override
  String get archiveEmptyTitle => 'No history yet';

  @override
  String archiveMonthHeader(int year, int month) {
    return '$month/$year';
  }

  @override
  String get searchHint => 'Search entries';

  @override
  String searchResults(int count) {
    return '$count found';
  }

  @override
  String get searchFailedTitle => 'Search failed';

  @override
  String get trashTitle => 'Recently deleted';

  @override
  String get trashHint =>
      'Kept for 30 days. After that it is removed along with its images.';

  @override
  String get trashEmptyTitle => 'Nothing deleted';

  @override
  String trashRemainingDays(int days) {
    return '$days days left';
  }

  @override
  String trashDeletedAt(String time) {
    return 'Deleted $time';
  }

  @override
  String get trashEmptyAll => 'Empty trash';

  @override
  String get trashEmptyAllBody =>
      'Entries and images in the trash are deleted permanently.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeSystem => 'Follow system';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsBodySize => 'Body text size';

  @override
  String get settingsReduceMotion => 'Reduce motion';

  @override
  String get settingsEditor => 'Editor';

  @override
  String get settingsWriting => 'Writing';

  @override
  String get settingsDefaultDate => 'Default date for new entries';

  @override
  String get settingsDefaultDateToday => 'Today';

  @override
  String get settingsAutosave => 'Autosave interval';

  @override
  String settingsAutosaveValue(String seconds) {
    return '$seconds s';
  }

  @override
  String get settingsData => 'Data';

  @override
  String get settingsBackup => 'Backup';

  @override
  String get settingsRestore => 'Restore';

  @override
  String get settingsExport => 'Export';

  @override
  String get settingsImport => 'Import';

  @override
  String get settingsTrash => 'Trash';

  @override
  String get settingsStorage => 'Location and size';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get settingsPrivacyBody =>
      'Stays on this device and is never uploaded. Export a backup regularly.';

  @override
  String get settingsAbout => 'About';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get backupNever => 'No backup yet';

  @override
  String backupLast(String time) {
    return 'Backed up $time';
  }

  @override
  String storageSummary(String size, int count) {
    return '$size · $count entries';
  }

  @override
  String get storageLocation => 'Uninstalling removes them.';

  @override
  String get backupSheetTitle => 'Backup and restore';

  @override
  String get backupCreate => 'Create backup';

  @override
  String get backupCreating => 'Packing…';

  @override
  String get backupCreated => 'Backup created';

  @override
  String get backupCreatedBody => 'Keep a copy off this phone.';

  @override
  String get backupShare => 'Share backup file';

  @override
  String get backupRestore => 'Restore from backup';

  @override
  String get backupRestoreTitle => 'Replace current data?';

  @override
  String get backupRestoreBody =>
      'Replaces the current entries. Cannot be undone.';

  @override
  String backupRestoreDone(int count) {
    return 'Restored $count entries';
  }

  @override
  String get exportMarkdown => 'Export Markdown';

  @override
  String get exportJson => 'Export JSON';

  @override
  String get importPickFiles => 'Pick Markdown or JSON files';

  @override
  String importDone(int count) {
    return 'Imported $count entries';
  }

  @override
  String get errorPersist => 'Could not write to the local database';

  @override
  String get errorAttachment => 'Could not process the image';

  @override
  String get errorBackup => 'Backup is damaged or from an incompatible version';

  @override
  String get errorImport => 'Import failed';

  @override
  String get errorNotFound => 'This entry no longer exists';

  @override
  String get errorUnknown => 'Something went wrong';

  @override
  String get undoDeleted => 'Moved to Recently deleted';

  @override
  String get undoAction => 'Undo';

  @override
  String get weekdayMon => 'Monday';

  @override
  String get weekdayTue => 'Tuesday';

  @override
  String get weekdayWed => 'Wednesday';

  @override
  String get weekdayThu => 'Thursday';

  @override
  String get weekdayFri => 'Friday';

  @override
  String get weekdaySat => 'Saturday';

  @override
  String get weekdaySun => 'Sunday';

  @override
  String get weekdayShortMon => 'M';

  @override
  String get weekdayShortTue => 'T';

  @override
  String get weekdayShortWed => 'W';

  @override
  String get weekdayShortThu => 'T';

  @override
  String get weekdayShortFri => 'F';

  @override
  String get weekdayShortSat => 'S';

  @override
  String get weekdayShortSun => 'S';

  @override
  String get onThisDay => 'On this day';

  @override
  String get readerPrevious => 'Previous';

  @override
  String get readerNext => 'Next';

  @override
  String get profileTitle => 'Profile';

  @override
  String profileDays(int count) {
    return '$count days with entries';
  }

  @override
  String get profileLocalOnly => 'stored on this device';

  @override
  String get profileRecords => 'My entries';

  @override
  String get profileData => 'Data and backup';

  @override
  String get reduceMotionAlways => 'Always reduce';

  @override
  String get openMenu => 'Open menu';

  @override
  String get heatmapTitle => 'Writing heatmap';

  @override
  String get heatmapLess => 'Less';

  @override
  String get heatmapMore => 'More';

  @override
  String heatmapSemantics(int weeks, int days) {
    return 'Writing heatmap: $days days written in the last $weeks weeks';
  }

  @override
  String get actionCopy => 'Copy text';

  @override
  String get actionCopied => 'Copied';

  @override
  String get actionPin => 'Pin';

  @override
  String get actionUnpin => 'Unpin';

  @override
  String get actionMoveToTrash => 'Move to trash';

  @override
  String get calendarLegendEntries => 'Has entries';

  @override
  String get calendarLegendHoliday => 'Public holiday';

  @override
  String get feedTodayBadge => 'Today';

  @override
  String dayOrdinal(int n) {
    return 'Day $n';
  }

  @override
  String memoriesCount(int count) {
    return '$count memories';
  }

  @override
  String onThisDayDate(String date) {
    return 'On this day · $date';
  }

  @override
  String imageCountShort(int count) {
    return '$count img';
  }

  @override
  String get todayEmptyBody =>
      'The first line you write is today\'s first page.';

  @override
  String get feedOlderEntriesHint =>
      'Latest 200 only — older ones are in the timeline';

  @override
  String get commentsHint => 'A note to yourself…';

  @override
  String get commentsSend => 'Send';

  @override
  String commentsToggle(int count) {
    return '$count comments';
  }

  @override
  String calendarStats(int total, int days) {
    return '$total entries · wrote on $days days';
  }

  @override
  String get searchRecent => 'Recently written';

  @override
  String get searchPrompts => 'Try these';

  @override
  String get searchPrompt1 => 'One ordinary thing today';

  @override
  String get searchPrompt2 => 'A time you changed your mind';

  @override
  String get searchFilterAll => 'All';

  @override
  String get searchFilterImages => 'With photos';

  @override
  String get searchFilterComments => 'With notes';

  @override
  String searchNotFoundTitle(String query) {
    return 'Nothing matches “$query”';
  }

  @override
  String get searchNotFoundHint => 'Try a shorter word, or just one term.';

  @override
  String get actionFavorite => 'Favorite';

  @override
  String get actionUnfavorite => 'Remove favorite';

  @override
  String get actionTags => 'Tags';

  @override
  String get actionComments => 'Write a note';

  @override
  String get actionExportEntry => 'Export entry';

  @override
  String get actionPreview => 'View full image';

  @override
  String get actionMoveImageUp => 'Move image up';

  @override
  String get actionMoveImageDown => 'Move image down';

  @override
  String get actionDeleteImage => 'Delete image';

  @override
  String get deleteImageTitle => 'Delete this image?';

  @override
  String get deleteImageBody =>
      'The image will be removed from this entry. This cannot be undone.';

  @override
  String get imageMoveBoundary => 'Already at the boundary';

  @override
  String get actionInsert => 'Insert';

  @override
  String get actionSave => 'Save';

  @override
  String get actionClose => 'Close';

  @override
  String get actionSearchEntry => 'Search in entry';

  @override
  String get editorHeading1 => 'Heading 1';

  @override
  String get editorHeading2 => 'Heading 2';

  @override
  String get editorHeading3 => 'Heading 3';

  @override
  String get editorDivider => 'Divider';

  @override
  String get editorChecklist => 'Checklist';

  @override
  String get editorInsertLink => 'Insert link';

  @override
  String get editorLinkHint => 'https://';

  @override
  String get entrySearchHint => 'Search this entry';

  @override
  String get searchPrevious => 'Previous match';

  @override
  String get searchNext => 'Next match';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get favoritesEmptyTitle => 'No favorite entries yet';

  @override
  String get tagsTitle => 'Tags';

  @override
  String get tagsSheetTitle => 'Tags for this entry';

  @override
  String get tagsCreateHint => 'New tag';

  @override
  String get tagsCreate => 'Create';

  @override
  String get tagsEmpty => 'No tags yet';

  @override
  String get tagsFilterTitle => 'Filter by tag';

  @override
  String get tagsSearchHint => 'Search tags';

  @override
  String get tagsManage => 'Manage tags';

  @override
  String get tagsRename => 'Rename tag';

  @override
  String get tagsDeleteTitle => 'Delete this tag?';

  @override
  String get tagsDeleteBody =>
      'Only the tag is removed. No entries are deleted.';

  @override
  String get tagsEmptyEntries => 'No entries with this tag yet';

  @override
  String get drawerCollections => 'Library';

  @override
  String get drawerJournal => 'Journal';

  @override
  String get drawerOrganize => 'Organize';

  @override
  String get drawerEntries => 'Entries';

  @override
  String get drawerCharacters => 'Characters';

  @override
  String get helpTitle => 'Help';

  @override
  String get helpWritingTitle => 'Writing and autosave';

  @override
  String get helpWritingBody =>
      'Open an entry and start writing. It saves automatically after you stop typing. Titles, text, images and tags stay on this device.';

  @override
  String get helpShortcutsTitle => 'Markdown shortcuts';

  @override
  String get helpShortcutsBody =>
      'At the start of a line, type #, ##, ###, -, 1., > or [ ] followed by a space for headings, lists, quotes and tasks. Type --- followed by a space for a divider.';

  @override
  String get helpImagesTitle => 'Managing images';

  @override
  String get helpImagesBody =>
      'Tap an image to view it full screen. Long press to move it up, move it down or delete it.';

  @override
  String get helpBackupTitle => 'Backup and migration';

  @override
  String get helpBackupBody =>
      'Export JSON or Markdown from Backup, or import Markdown from other apps. A preview shows entry, image and conflict counts before importing.';

  @override
  String get importConfirmTitle => 'Confirm import';

  @override
  String importConfirmBody(
    int entries,
    int images,
    int conflicts,
    int skipped,
  ) {
    return 'Import $entries entries and $images images; skip $conflicts duplicate entries and $skipped unsupported files.';
  }

  @override
  String get importNothingToImport => 'No entries to import';

  @override
  String get actionSaveTemplate => 'Save as template';

  @override
  String get actionInsertTemplate => 'Insert template';

  @override
  String get actionRelations => 'Related entries';

  @override
  String get actionProperties => 'Add properties';

  @override
  String get actionAdd => 'Add';

  @override
  String get templateNameHint => 'Template name';

  @override
  String get templateSaved => 'Template saved';

  @override
  String get templatesEmpty => 'No templates yet';

  @override
  String get propertyKeyHint => 'Property';

  @override
  String get propertyValueHint => 'Value';
}
