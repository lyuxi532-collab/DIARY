import 'package:flutter/material.dart';

/// Persisted appearance/editor preferences (FR-024).
@immutable
class SettingsState {
  const SettingsState({
    this.themeMode = AppThemeMode.system,
    this.bodySize = 16,
    this.reduceMotion = ReduceMotionMode.system,
    this.autosaveIntervalMs = 700,
    this.lastBackupAt,
  });

  factory SettingsState.fromMap(Map<String, String> map) {
    final theme = AppThemeMode.values.firstWhere(
      (mode) => mode.name == map['theme_mode'],
      orElse: () => AppThemeMode.system,
    );
    final body = double.tryParse(map['body_size'] ?? '') ?? 16;
    final reduceMotion = switch (map['reduce_motion']) {
      'always' => ReduceMotionMode.always,
      _ => ReduceMotionMode.system,
    };
    return SettingsState(
      themeMode: theme,
      bodySize: body.clamp(14, 24),
      reduceMotion: reduceMotion,
      autosaveIntervalMs:
          int.tryParse(map['autosave_interval_ms'] ?? '') ?? 700,
      lastBackupAt: int.tryParse(map['last_backup_at'] ?? ''),
    );
  }

  final AppThemeMode themeMode;

  /// Body font size in logical pixels, adjustable from Settings.
  final double bodySize;
  final ReduceMotionMode reduceMotion;
  final int autosaveIntervalMs;
  final int? lastBackupAt;

  ThemeMode get materialThemeMode => switch (themeMode) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
  };

  Duration get autosaveDebounce => Duration(milliseconds: autosaveIntervalMs);

  SettingsState copyWith({
    AppThemeMode? themeMode,
    double? bodySize,
    ReduceMotionMode? reduceMotion,
    int? autosaveIntervalMs,
    int? lastBackupAt,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      bodySize: bodySize ?? this.bodySize,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      autosaveIntervalMs: autosaveIntervalMs ?? this.autosaveIntervalMs,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
    );
  }

  Map<String, String> toMap() => <String, String>{
    'theme_mode': themeMode.name,
    'body_size': bodySize.toStringAsFixed(0),
    'reduce_motion': reduceMotion.name,
    'autosave_interval_ms': autosaveIntervalMs.toString(),
    if (lastBackupAt != null) 'last_backup_at': lastBackupAt.toString(),
  };
}

enum AppThemeMode { system, light, dark }

/// How the app treats animation. Reducing motion never removes feedback, it
/// swaps movement for cross-fades (see `AppMotion.resolve`).
enum ReduceMotionMode { system, always }
