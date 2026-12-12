import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/model/exercise_model.dart';
import 'dart:convert';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:aplikasi_gym/service/local_database.dart';
import 'package:aplikasi_gym/service/catalog_store.dart';
import 'package:aplikasi_gym/view/schedule/schedule_exercise_picker_page.dart';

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
    'ScheduleExercisePickerPage loads exercises and returns selected on tap',
    (tester) async {
      const item = ExerciseModel(
        exerciseId: 'test-squat',
        name: 'Barbell Squat',
        muscle: 'quadriceps',
        equipment: 'barbell',
        difficulty: 'expert',
        instructions: 'Squat down safely',
      );
      await database.insert('exercise_catalog', {
        'id': item.exerciseId,
        'snapshot': jsonEncode(item.toMap()),
      });

      ExerciseModel? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                selected = await Navigator.push<ExerciseModel>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ScheduleExercisePickerPage(),
                  ),
                );
              },
              child: const Text('Open Picker'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Picker'));
      await tester.pumpAndSettle();

      expect(find.text('Barbell Squat'), findsOneWidget);
      expect(
        find.text('${item.primaryBodyPart} • ${item.primaryTarget}'),
        findsOneWidget,
      );

      await tester.tap(find.text('Barbell Squat'));
      await tester.pumpAndSettle();

      expect(selected?.name, 'Barbell Squat');
    },
  );
}
