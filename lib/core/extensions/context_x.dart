import 'package:flutter/material.dart';

extension ContextX on BuildContext {
  ThemeData get theme => Theme.of(this);

  ColorScheme get colors => Theme.of(this).colorScheme;

  TextTheme get textTheme => Theme.of(this).textTheme;

  /// Replaces any visible snackbar with a new one.
  void showSnack(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(this);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? colors.error : null,
          showCloseIcon: isError,
          closeIconColor: isError ? colors.onError : null,
        ),
      );
  }

  /// "Mon, Dec 1, 2026" in the device locale, using Flutter's built-in
  /// localizations (no extra date package needed).
  String formatDate(DateTime date) =>
      MaterialLocalizations.of(this).formatMediumDate(date);

  String formatTime(DateTime date) => MaterialLocalizations.of(
    this,
  ).formatTimeOfDay(TimeOfDay.fromDateTime(date));
}
