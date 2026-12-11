/// Undoes the last destructive action (used by "Undo" SnackBars).
typedef UndoAction = Future<void> Function();
