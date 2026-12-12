import 'package:flutter/material.dart';

/// Short access to the theme, so UI code never hardcodes colours or text
/// styles.
extension ThemeContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;

  TextTheme get textStyles => Theme.of(this).textTheme;

  /// Shows a SnackBar, replacing the current one. It always closes by
  /// itself: since Flutter 3.29 a SnackBar with an action stays until it is
  /// dismissed unless `persist: false` is set.
  void showSnack(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), action: action, persist: false),
      );
  }
}

extension StringX on String {
  /// "chicken breast" -> "chicken_breast", the format `filter.php?i=` expects.
  String get asApiIngredient => trim().replaceAll(' ', '_');

  /// "beef" -> "Beef".
  String get capitalized =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}
