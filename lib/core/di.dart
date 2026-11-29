import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import '../core/storage/attachment_store.dart';
import '../core/utils/local_date.dart';
import '../features/journal/data/journal_repository.dart';
import '../features/journal/data/welcome_note.dart';
import '../features/settings/data/settings_repository.dart';

final attachmentStoreProvider = Provider<AttachmentStore>((ref) {
  return AttachmentStore(uuid: ref.watch(uuidProvider));
});

/// The one journal repository every feature uses.
final journalRepositoryProvider = Provider<JournalRepository>((ref) {
  return JournalRepository(
    db: ref.watch(appDatabaseProvider),
    clock: ref.watch(systemClockProvider),
    attachments: ref.watch(attachmentStoreProvider),
    deviceId: () => ref.read(deviceIdProvider.future),
    uuid: ref.watch(uuidProvider),
  );
});

/// Writes the one-time welcome note into a fresh install.
final welcomeSeedProvider = FutureProvider<void>((ref) async {
  final prefs = ref.watch(settingsRepositoryProvider);
  if (await prefs.read('welcome_note_v2') == '1') {
    return;
  }
  final repository = ref.watch(journalRepositoryProvider);
  // One guide note per install, even if the user already wrote something.
  if (await prefs.read('welcome_note_v1') != '1') {
    await repository.seedWelcomeNote(welcomeNoteText);
  }
  // Installs that got the pre-rename copy get it rewritten in place.
  await repository.rewriteStaleWelcomeNotes(
    oldPrefix: oldWelcomeNotePrefix,
    text: welcomeNoteText,
  );
  await prefs.write('welcome_note_v1', '1');
  await prefs.write('welcome_note_v2', '1');
});

/// Runs the 30-day trash sweep once per launch (FR-030). Watched by the app
/// root; failure is non-fatal by design.
final trashJanitorProvider = FutureProvider<void>((ref) async {
  final repository = ref.watch(journalRepositoryProvider);
  await repository.purgeEmptyEntries();
  await repository.purgeExpired();
});

/// Today's owning date, refreshed at midnight.
///
/// A plain `Provider` froze the home page on the day the app was opened: leave
/// it running past 00:00 and yesterday's entries stayed on screen.
final todayProvider = NotifierProvider<TodayNotifier, LocalDate>(
  TodayNotifier.new,
);

class TodayNotifier extends Notifier<LocalDate> {
  Timer? _timer;

  @override
  LocalDate build() {
    ref.onDispose(() => _timer?.cancel());
    final today = LocalDate.fromDateTime(ref.watch(systemClockProvider).now());
    _scheduleMidnight();
    return today;
  }

  void _scheduleMidnight() {
    _timer?.cancel();
    final now = ref.read(systemClockProvider).now();
    final next = DateTime(now.year, now.month, now.day + 1);
    final delay = next.difference(now) + const Duration(seconds: 1);
    _timer = Timer(delay, () {
      state = LocalDate.fromDateTime(ref.read(systemClockProvider).now());
      _scheduleMidnight();
    });
  }
}
