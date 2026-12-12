import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/model/exercise_model.dart';
import 'package:aplikasi_gym/model/schedule.dart';
import 'package:aplikasi_gym/view/workout/active_workout_session_page.dart';
import 'package:aplikasi_gym/view/schedule/schedule_exercise_picker_page.dart';
import 'dart:convert';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:aplikasi_gym/service/local_database.dart';
import 'package:aplikasi_gym/service/catalog_store.dart';

void main() {
  late Database database;
  setUp(() async {
    sqfliteFfiInit();
    database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await database.execute(
      'CREATE TABLE exercise_catalog (id TEXT PRIMARY KEY, snapshot TEXT NOT NULL)',
    );
    await database.execute(
      'CREATE TABLE favorites (id TEXT PRIMARY KEY, snapshot TEXT NOT NULL)',
    );
    await database.execute(
      'CREATE TABLE catalog_state (id INTEGER PRIMARY KEY, cursor TEXT, complete INTEGER, total INTEGER, cursors TEXT)',
    );
    await database.insert('catalog_state', {
      'id': 1,
      'complete': 1,
      'total': 1,
      'cursors': '[]',
    });
    LocalDatabase.setDatabaseForTesting(database);
  });
  tearDown(() async {
    CatalogStore.instance.items.clear();
    CatalogStore.instance.favorites.clear();
    LocalDatabase.setDatabaseForTesting(null);
    await database.close();
  });

  testWidgets(
    'picker selection appends active row, preserving edited values and preventing case-insensitive duplicates',
    (t) async {
      const item = ExerciseModel(
        exerciseId: 'test-cable-row',
        name: 'Cable Row',
        muscle: 'middle_back',
        equipment: 'cable',
        instructions: 'Pull',
      );
      await database.insert('exercise_catalog', {
        'id': item.exerciseId,
        'snapshot': jsonEncode(item.toMap()),
      });
      final schedule = WorkoutSchedule(
        id: 's',
        name: 'Session',
        weekdays: [1],
        exercises: [
          const ScheduleExercise(
            name: 'Squat',
            muscle: 'legs',
            equipment: 'barbell',
            sets: 3,
            reps: 10,
          ),
        ],
      );
      await t.pumpWidget(
        MaterialApp(
          home: ActiveWorkoutSessionPage(
            schedule: schedule,
            onComplete: (_) async => true,
            pickExercise: (context) => Navigator.push<ExerciseModel>(
              context,
              MaterialPageRoute(
                builder: (_) => const ScheduleExercisePickerPage(),
              ),
            ),
          ),
        ),
      );
      await t.enterText(find.byType(TextField).at(1), '77');
      await t.dragUntilVisible(
        find.text('Add Exercise'),
        find.byType(ListView),
        const Offset(0, -250),
      );
      await t.tap(find.text('Add Exercise'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cable Row'));
      await t.pumpAndSettle();
      expect(find.text('Cable Row'), findsOneWidget);
      expect(find.text('77'), findsOneWidget);
      await t.dragUntilVisible(
        find.text('Add Exercise'),
        find.byType(ListView),
        const Offset(0, -250),
      );
      await t.tap(find.text('Add Exercise'));
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('77'), findsOneWidget);
      expect(find.text('Cable Row'), findsOneWidget);
      await t.dragUntilVisible(
        find.text('Add Exercise'),
        find.byType(ListView),
        const Offset(0, -250),
      );
      await t.tap(find.text('Add Exercise'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cable Row'));
      await t.pumpAndSettle();
      expect(
        find.text('Latihan "Cable Row" sudah ada di sesi ini.'),
        findsOneWidget,
      );
    },
  );
}
