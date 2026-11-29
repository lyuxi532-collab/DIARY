import 'package:flutter_test/flutter_test.dart';
import 'package:pagelog/features/settings/domain/settings_state.dart';

void main() {
  group('SettingsState', () {
    test('round-trips through the preferences map', () {
      const state = SettingsState(
        themeMode: AppThemeMode.dark,
        bodySize: 18,
        reduceMotion: ReduceMotionMode.always,
        autosaveIntervalMs: 1000,
      );
      final restored = SettingsState.fromMap(state.toMap());
      expect(restored.themeMode, AppThemeMode.dark);
      expect(restored.bodySize, 18);
      expect(restored.reduceMotion, ReduceMotionMode.always);
      expect(restored.autosaveIntervalMs, 1000);
      expect(restored.autosaveDebounce, const Duration(milliseconds: 1000));
    });

    test('unknown or legacy values fall back to safe defaults', () {
      final restored = SettingsState.fromMap(<String, String>{
        'theme_mode': 'sepia',
        'body_size': '999',
        'reduce_motion': 'off',
        'autosave_interval_ms': 'nope',
      });
      expect(restored.themeMode, AppThemeMode.system);
      expect(restored.bodySize, 24);
      expect(restored.reduceMotion, ReduceMotionMode.system);
      expect(restored.autosaveIntervalMs, 700);
    });

    test('copyWith only changes what is passed', () {
      const state = SettingsState();
      final next = state.copyWith(bodySize: 20);
      expect(next.bodySize, 20);
      expect(next.themeMode, state.themeMode);
      expect(next.reduceMotion, state.reduceMotion);
    });
  });
}
