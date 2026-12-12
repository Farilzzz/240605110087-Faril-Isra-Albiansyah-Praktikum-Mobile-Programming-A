import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:aplikasi_gym/service/local_auth.dart';
import 'package:aplikasi_gym/service/schedule_repository.dart';
import 'package:aplikasi_gym/service/workout_log_repository.dart';
import 'package:aplikasi_gym/model/schedule.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  late Database db;
  late LocalAuth auth;
  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 4,
        onCreate: (d, _) async {
          await d.execute(
            'CREATE TABLE users (id TEXT PRIMARY KEY, email TEXT NOT NULL UNIQUE, password_hash TEXT NOT NULL, salt TEXT NOT NULL, name TEXT NOT NULL, weight_kg REAL, height_cm REAL, goal TEXT, experience TEXT, frequency INTEGER)',
          );
          await d.execute(
            'CREATE TABLE schedules (id TEXT PRIMARY KEY, owner TEXT NOT NULL, name TEXT NOT NULL, weekdays TEXT NOT NULL, exercises TEXT NOT NULL, created_at TEXT NOT NULL, workout_minutes INTEGER, reminder_minutes INTEGER, reminder_enabled INTEGER NOT NULL DEFAULT 0)',
          );
          await d.execute(
            'CREATE TABLE workout_logs (id TEXT PRIMARY KEY, owner TEXT NOT NULL, type TEXT NOT NULL, status TEXT, schedule_id TEXT, schedule_name TEXT, start_time TEXT, end_time TEXT, completed_at TEXT, created_at TEXT NOT NULL, accumulated_seconds INTEGER DEFAULT 0, duration_seconds INTEGER DEFAULT 0, exercises TEXT, metadata TEXT, exercise_name TEXT, sets INTEGER, reps INTEGER, weight_kg REAL)',
          );
          await d.execute(
            'CREATE TABLE schedule_occurrences (id INTEGER PRIMARY KEY AUTOINCREMENT, schedule_id TEXT NOT NULL, owner TEXT NOT NULL DEFAULT "", name TEXT NOT NULL, due_at TEXT NOT NULL, status TEXT NOT NULL DEFAULT "scheduled", UNIQUE(schedule_id, due_at))',
          );
        },
      ),
    );
    auth = LocalAuth(dbProvider: () async => db);
  });
  tearDown(() async {
    await db.close();
  });

  test(
    'register hashes passwords and rejects normalized duplicate emails',
    () async {
      final user = await auth.register(
        ' User@Example.COM ',
        'Correct horse battery staple',
      );
      final row = (await db.query('users')).single;
      expect(row['email'], 'user@example.com');
      expect(row['password_hash'], isNot('Correct horse battery staple'));
      expect(row['salt'], isNotEmpty);
      expect(
        (await auth.login(
          'USER@example.com',
          'Correct horse battery staple',
        ))?.id,
        user.id,
      );
      expect(await auth.login('user@example.com', 'incorrect'), isNull);
      await expectLater(
        auth.register('user@example.com', 'another valid password'),
        throwsStateError,
      );
    },
  );

  test(
    'onboarding requires valid metrics and persists editable private profile',
    () async {
      final user = await auth.register('one@example.com', 'valid password 123');
      await expectLater(
        auth.completeProfile(
          user.id,
          name: 'A',
          weightKg: 0,
          heightCm: 170,
          goal: 'Strength',
        ),
        throwsArgumentError,
      );
      expect((await auth.getUser(user.id))!.onboarded, isFalse);
      await auth.completeProfile(
        user.id,
        name: 'Ada',
        weightKg: 65,
        heightCm: 170,
        goal: 'Strength',
      );
      expect((await auth.getUser(user.id))!.onboarded, isTrue);
      await auth.completeProfile(
        user.id,
        name: 'Ada',
        weightKg: 66,
        heightCm: 171,
        goal: 'Health',
        experience: 'Beginner',
        frequency: 3,
      );
      expect((await auth.getUser(user.id))!.goal, 'Health');
    },
  );

  test(
    'owner-scoped reads and mutations cannot touch legacy or other users',
    () async {
      final a = (await auth.register('a@example.com', 'valid password 123')).id;
      final b = (await auth.register('b@example.com', 'valid password 123')).id;
      final ar = LocalScheduleRepository(dbProvider: () async => db, owner: a);
      final br = LocalScheduleRepository(dbProvider: () async => db, owner: b);
      final al = LocalWorkoutLogRepository(
        dbProvider: () async => db,
        owner: a,
      );
      final bl = LocalWorkoutLogRepository(
        dbProvider: () async => db,
        owner: b,
      );
      await ar.save(
        WorkoutSchedule(
          id: 'owned',
          name: 'Mine',
          weekdays: [1],
          exercises: [
            ScheduleExercise(
              name: 'Squat',
              muscle: 'legs',
              equipment: 'barbell',
              sets: 3,
              reps: 8,
            ),
          ],
        ),
      );
      await db.insert('schedules', {
        'id': 'legacy',
        'owner': '',
        'name': 'Old',
        'weekdays': '[]',
        'exercises': '[]',
        'created_at': DateTime.now().toIso8601String(),
      });
      expect((await br.watch().first), isEmpty);
      await br.delete('owned');
      expect((await ar.watch().first).map((s) => s.id), ['owned']);
      await expectLater(
        br.save(
          WorkoutSchedule(
            id: 'owned',
            name: 'Hijack',
            weekdays: [1],
            exercises: [
              ScheduleExercise(
                name: 'Squat',
                muscle: 'legs',
                equipment: 'barbell',
                sets: 3,
                reps: 8,
              ),
            ],
          ),
        ),
        throwsStateError,
      );
      await al.saveDraft('draft', {'schedule_id': 'owned'});
      await bl.discardDraft('draft');
      expect((await al.getAllDrafts()).map((e) => e['id']), ['draft']);
      await bl.deleteLog('draft');
      expect((await al.getAllDrafts()).length, 1);
      expect(await bl.getActiveSession(), isNull);
      expect(
        (await db.query(
          'schedules',
          where: 'id = ?',
          whereArgs: ['legacy'],
        )).single['owner'],
        '',
      );
    },
  );
}
