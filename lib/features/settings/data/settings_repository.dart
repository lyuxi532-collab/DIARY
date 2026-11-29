import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../domain/settings_state.dart';

/// Preferences live in Drift so there is exactly one source of truth.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Stream<SettingsState> watch() {
    return _db
        .select(_db.appPreferences)
        .watch()
        .map(
          (rows) => SettingsState.fromMap(<String, String>{
            for (final row in rows) row.key: row.value,
          }),
        );
  }

  Future<String?> read(String key) async {
    final rows = await (_db.select(
      _db.appPreferences,
    )..where((t) => t.key.equals(key))).get();
    return rows.isEmpty ? null : rows.first.value;
  }

  Future<void> write(String key, String value) async {
    await _db
        .into(_db.appPreferences)
        .insertOnConflictUpdate(
          AppPreferencesCompanion.insert(key: key, value: value),
        );
  }

  Future<void> writeAll(Map<String, String> values) async {
    await _db.transaction(() async {
      for (final entry in values.entries) {
        await write(entry.key, entry.value);
      }
    });
  }
}

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(appDatabaseProvider));
});

/// Persisted settings. Defaults are synchronous so the first frame is correct.
final settingsProvider = StreamProvider<SettingsState>((ref) {
  return ref.watch(settingsRepositoryProvider).watch();
});

/// Current settings with defaults applied while the stream warms up.
final currentSettingsProvider = Provider<SettingsState>((ref) {
  return ref
      .watch(settingsProvider)
      .maybeWhen(data: (value) => value, orElse: () => const SettingsState());
});

/// Install-scoped device id, created on first launch (PRD §9.1 / §10).
final deviceIdProvider = FutureProvider<String>((ref) async {
  final repo = ref.watch(settingsRepositoryProvider);
  final existing = await repo.read('device_id');
  if (existing != null && existing.isNotEmpty) {
    return existing;
  }
  final id = ref.watch(uuidProvider).v4();
  await repo.write('device_id', id);
  return id;
});

/// The synchronous device id once loaded; repositories await the future
/// provider directly at write time.
final deviceIdSyncProvider = Provider<String?>((ref) {
  return ref.watch(deviceIdProvider).value;
});
