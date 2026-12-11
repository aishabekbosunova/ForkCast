import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/data/db/app_database.dart';

/// A fresh in-memory database, closed after the test.
AppDatabase createTestDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return db;
}

/// A fixed clock for repeatable tests.
DateTime fixedNow() => DateTime(2026, 12, 12, 9);
