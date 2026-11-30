import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/preferences_service.dart';

/// Light / dark / system theme, remembered between app launches.
///
/// A Cubit (the simpler sibling of a Bloc: methods instead of events) is
/// enough here, since there is a single action: "set the theme mode".
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._preferences) : super(_preferences.themeMode);

  final PreferencesService _preferences;

  Future<void> setThemeMode(ThemeMode mode) async {
    emit(mode);
    await _preferences.setThemeMode(mode);
  }
}
