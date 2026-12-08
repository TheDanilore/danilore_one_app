import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  static const String _prefKey = 'app_user_theme_mode';

  SharedPreferences? _prefs;

  ThemeCubit([SharedPreferences? prefs])
    : _prefs = prefs,
      super(_readInitialTheme(prefs)) {
    if (_prefs == null) {
      _loadSavedTheme();
    }
  }

  static ThemeMode _readInitialTheme(SharedPreferences? prefs) {
    final modeStr = prefs?.getString(_prefKey);
    return switch (modeStr) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
  }

  Future<void> _loadSavedTheme() async {
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      _prefs = prefs;
      final modeStr = prefs.getString(_prefKey);
      if (modeStr != null) {
        final mode = _readInitialTheme(prefs);
        if (!isClosed && state != mode) {
          emit(mode);
        }
        LoggerService.i(
          'Tema recuperado de preferencias: $modeStr',
          tag: 'ThemeCubit',
        );
      }
    } catch (e) {
      LoggerService.w(
        'Error cargando tema de preferencias: $e',
        tag: 'ThemeCubit',
      );
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state == mode) return;

    emit(mode);
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      _prefs = prefs;
      final modeStr =
          mode == ThemeMode.dark
              ? 'dark'
              : mode == ThemeMode.light
              ? 'light'
              : 'system';
      await prefs.setString(_prefKey, modeStr);
      LoggerService.i(
        'Tema guardado en preferencias: $modeStr',
        tag: 'ThemeCubit',
      );
    } catch (e) {
      LoggerService.e(
        'Error guardando tema en preferencias: $e',
        tag: 'ThemeCubit',
      );
    }
  }

  Future<void> toggleTheme({Brightness? platformBrightness}) async {
    final currentlyDark =
        state == ThemeMode.dark ||
        (state == ThemeMode.system && platformBrightness == Brightness.dark);
    final nextMode = currentlyDark ? ThemeMode.light : ThemeMode.dark;
    await setThemeMode(nextMode);
  }

  bool get isDarkMode => state == ThemeMode.dark;

  bool isDarkEffective(BuildContext context) =>
      state == ThemeMode.system
          ? Theme.of(context).brightness == Brightness.dark
          : state == ThemeMode.dark;
}
