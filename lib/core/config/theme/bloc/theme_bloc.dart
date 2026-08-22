import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'package:wiz_player/core/config/theme/bloc/theme_event.dart';

class ThemeBloc extends Bloc<ThemeEvent, ThemeMode> {
  static const String _themeKey = 'theme_mode';

  ThemeBloc() : super(_loadInitialTheme()) {
    on<ToggleTheme>((event, emit) {
      final nextMode =
          state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
      _saveTheme(nextMode);
      emit(nextMode);
    });
  }

  static ThemeMode _loadInitialTheme() {
    try {
      final box = Hive.box('app_storage');
      final savedTheme = box.get(_themeKey) as String?;
      if (savedTheme == 'dark') {
        return ThemeMode.dark;
      } else if (savedTheme == 'light') {
        return ThemeMode.light;
      }
    } catch (_) {}
    return ThemeMode.light;
  }

  static void _saveTheme(ThemeMode mode) {
    try {
      final box = Hive.box('app_storage');
      box.put(_themeKey, mode == ThemeMode.dark ? 'dark' : 'light');
    } catch (_) {}
  }
}
