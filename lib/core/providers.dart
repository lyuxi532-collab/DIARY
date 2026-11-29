import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'database/app_database.dart';
import 'utils/clock.dart';

/// Composition root seams. Everything with a side effect is injected here so
/// tests can override it without touching the widgets.
final systemClockProvider = Provider<Clock>((ref) => const SystemClock());

final uuidProvider = Provider<Uuid>((ref) => const Uuid());

/// App tuning that is not user-facing configuration.
class AppConfig {
  const AppConfig({
    this.autosaveDebounce = const Duration(milliseconds: 700),
    this.imageMaxEdge = 2400,
    this.imageQuality = 88,
  });

  /// PRD §8.7: 500–800ms debounce.
  final Duration autosaveDebounce;
  final int imageMaxEdge;
  final int imageQuality;
}

final appConfigProvider = Provider<AppConfig>((ref) => const AppConfig());

/// The database is opened lazily and closed with the provider scope.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase.open();
  ref.onDispose(database.close);
  return database;
});
