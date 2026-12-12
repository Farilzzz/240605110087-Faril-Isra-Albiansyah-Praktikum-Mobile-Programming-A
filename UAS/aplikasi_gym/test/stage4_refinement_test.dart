import 'dart:async';
import 'package:aplikasi_gym/controller/workout_log_controller.dart';
import 'package:aplikasi_gym/model/exercise_model.dart';
import 'package:aplikasi_gym/model/schedule.dart';
import 'package:aplikasi_gym/model/workout_session.dart';
import 'package:aplikasi_gym/service/workout_log_repository.dart';
import 'package:aplikasi_gym/view/workout/active_workout_session_page.dart';
import 'package:aplikasi_gym/view/workout/workout_log_page.dart';
// cloud_firestore removed
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class DelayedRepository extends InMemoryWorkoutLogRepository {
  final pending = <Completer<void>>[];
  final ids = <String>[];
  @override
  Future<void> saveSession(String sessionId, Map<String, dynamic> data) async {
    ids.add(sessionId);
    final completer = Completer<void>();
    pending.add(completer);
    await completer.future;
    await super.saveSession(sessionId, data);
  }
}

WorkoutSession session(DateTime start) => WorkoutSession(
  id: '',
  name: 'Leg Day',
  scheduleId: 'schedule',
  start: start,
  end: start.add(const Duration(seconds: 35)),
  exercises: [
    SessionExercise.parse(
      name: 'Squat',
      targetSets: 3,
      targetReps: 10,
      sets: '2',
      reps: '8',
      weight: '',
    ),
  ],
);

void main() {
  tearDown(() => Get.reset());

  test(
    'seconds survive Timestamp serialization and duration formatting boundaries',
    () {
      final start = DateTime(2026, 10, 20, 9);
      for (final pair in <int, String>{
        0: '0 min 00 sec',
        1: '0 min 01 sec',
        59: '0 min 59 sec',
        60: '1 min 00 sec',
        65: '1 min 05 sec',
        3600: '60 min 00 sec',
      }.entries) {
        final original = session(start);
        final copy = WorkoutSession.fromMap('id', {
          ...original.toMap(),
          'end_time': start.add(Duration(seconds: pair.key)).toIso8601String(),
        });
        expect(copy.start, start);
        expect(copy.duration.inSeconds, pair.key);
        expect(formatWorkoutDuration(copy.duration), pair.value);
      }
    },
  );

  test(
    'retry uses attempt ID but simultaneous and subsequent attempts do not collide',
    () async {
      final repo = DelayedRepository();
      final controller = WorkoutLogController(repository: repo);
      final start = DateTime(2026, 10, 20, 9);
      final a = session(start);
      final b = session(start.add(const Duration(minutes: 1)));
      final first = controller.saveSession(a, stableId: 'attempt-a');
      await Future<void>.delayed(Duration.zero);
      expect(repo.ids, ['attempt-a']);
      expect(
        await controller.saveSession(b, stableId: 'attempt-b'),
        false,
      ); // busy; no overwrite
      repo.pending.single.complete();
      expect(await first, true);
      final second = controller.saveSession(b, stableId: 'attempt-b');
      await Future<void>.delayed(Duration.zero);
      expect(repo.ids, ['attempt-a', 'attempt-b']);
      repo.pending.last.complete();
      expect(await second, true);
      final logs = await repo.watchLogs().first;
      expect(logs.map((e) => e['id']).toSet(), {'attempt-a', 'attempt-b'});
      controller.onClose();
    },
  );

  testWidgets(
    'saved session reloads in a fresh controller and deletion recalculates progress',
    (t) async {
      final repo = InMemoryWorkoutLogRepository();
      final original = session(DateTime(2026, 10, 20, 9));
      final c1 = WorkoutLogController(repository: repo);
      expect(await c1.saveSession(original, stableId: 'one'), true);
      c1.onClose();

      final c2 = WorkoutLogController(repository: repo);
      Get.put(c2);
      await t.pumpWidget(
        const GetMaterialApp(home: Scaffold(body: SizedBox())),
      );
      c2.fetchLogs();
      await t.pumpAndSettle();

      final loaded = WorkoutSession.fromMap('one', c2.logList.single);
      expect(loaded.duration.inSeconds, 35);
      expect(loaded.totalSets, 2);
      expect(loaded.totalReps, 16);
      expect(
        WorkoutProgress.calculate(
          c2.logList,
          DateTime(2026, 10, 20, 12),
        ).completedSessions,
        1,
      );
      await c2.deleteLog('one');
      await t.pump();
      await t.pump(const Duration(seconds: 4));
      await t.pumpAndSettle();
      expect(
        WorkoutProgress.calculate(
          c2.logList,
          DateTime(2026, 10, 20, 12),
        ).completedSessions,
        0,
      );
      c2.onClose();
    },
  );

  test(
    'sets and reps metrics correctly calculate sums per set and reps per set',
    () {
      final session = WorkoutSession(
        id: 'sess',
        name: 'Upper Body',
        start: DateTime(2026, 10, 20, 10),
        end: DateTime(2026, 10, 20, 10, 45),
        exercises: [
          SessionExercise.parse(
            name: 'Bench Press',
            targetSets: 3,
            targetReps: 10,
            sets: '3',
            reps: '10',
            weight: '60',
          ),
          SessionExercise.parse(
            name: 'Incline Dumbbell Press',
            targetSets: 4,
            targetReps: 12,
            sets: '4',
            reps: '12',
            weight: '20',
          ),
        ],
      );
      expect(session.totalSets, 7); // 3 + 4
      expect(session.totalReps, 78); // 3*10 + 4*12 = 30 + 48 = 78
    },
  );

  test(
    'weekly Monday local start incl midnight excludes future, manual logs counted in exercises only',
    () {
      // Reference now: Tuesday 2026-10-20 at 14:00
      final now = DateTime(2026, 10, 20, 14);
      // Monday of this week at midnight: 2026-10-19 00:00:00
      final mondayMidnight = DateTime(2026, 10, 19, 0, 0, 0);
      final mondayNoon = DateTime(2026, 10, 19, 12, 0, 0);
      final sundayBefore = DateTime(2026, 10, 18, 23, 59, 59);
      final futureWednesday = DateTime(2026, 10, 21, 10, 0, 0);

      final logs = <Map<String, dynamic>>[
        // Session at Monday exactly midnight
        {
          'type': 'session',
          'completed_at': mondayMidnight.toIso8601String(),
          'exercises': [{}, {}],
        },
        // Session on Monday noon
        {
          'type': 'session',
          'completed_at': mondayNoon.toIso8601String(),
          'exercises': [{}],
        },
        // Session on Sunday (previous week)
        {
          'type': 'session',
          'completed_at': sundayBefore.toIso8601String(),
          'exercises': [{}],
        },
        // Session with future timestamp (Wednesday)
        {
          'type': 'session',
          'completed_at': futureWednesday.toIso8601String(),
          'exercises': [{}],
        },
        // Manual logs (not counted in completedSessions or sessionsThisWeek, but counted in loggedExercises)
        {'exercise_name': 'Push-up', 'sets': 3, 'reps': 15, 'weight_kg': 0},
        {'exercise_name': 'Pull-up', 'sets': 3, 'reps': 8, 'weight_kg': 0},
      ];

      final progress = WorkoutProgress.calculate(logs, now);
      expect(
        progress.completedSessions,
        4,
      ); // all 4 sessions regardless of week
      expect(
        progress.sessionsThisWeek,
        2,
      ); // Monday midnight + Monday noon (excludes Sunday and future Wednesday)
      expect(
        progress.loggedExercises,
        7,
      ); // 2 + 1 + 1 + 1 (session exercises) + 2 manual = 7
    },
  );

  test('manual log repository legacy CRUD: add, edit, and delete', () async {
    final repo = InMemoryWorkoutLogRepository();

    await repo.addSingleLog({
      'exercise_name': 'Dumbbell Curl',
      'sets': 3,
      'reps': 12,
      'weight_kg': 15.0,
    });

    var list = await repo.watchLogs().first;
    expect(list.length, 1);
    expect(list.first['exercise_name'], 'Dumbbell Curl');
    expect(list.first['sets'], 3);
    expect(list.first['reps'], 12);
    expect(list.first['weight_kg'], 15.0);
    final logId = list.first['id'] as String;

    await repo.updateSingleLog(logId, {
      'exercise_name': 'Hammer Curl',
      'sets': 4,
      'reps': 10,
      'weight_kg': 17.5,
    });

    list = await repo.watchLogs().first;
    expect(list.length, 1);
    expect(list.first['exercise_name'], 'Hammer Curl');
    expect(list.first['sets'], 4);
    expect(list.first['reps'], 10);
    expect(list.first['weight_kg'], 17.5);

    await repo.deleteLog(logId);
    list = await repo.watchLogs().first;
    expect(list, isEmpty);
  });

  testWidgets(
    'original schedule is deeply immutable across workout completion and extra exercise',
    (t) async {
      final originalSchedule = WorkoutSchedule(
        id: 'sched-101',
        name: 'Legs & Core',
        weekdays: [1, 3, 5],
        exercises: [
          const ScheduleExercise(
            name: 'Barbell Squat',
            muscle: 'quadriceps',
            equipment: 'barbell',
            sets: 4,
            reps: 8,
            weight: 80,
          ),
          const ScheduleExercise(
            name: 'Plank',
            muscle: 'abs',
            equipment: 'bodyweight',
            sets: 3,
            reps: 60,
          ),
        ],
      );

      // Deep snapshot of original schedule map before starting workout
      final snapshotBefore = originalSchedule.toMap();

      WorkoutSession? savedSession;
      await t.pumpWidget(
        MaterialApp(
          home: ActiveWorkoutSessionPage(
            schedule: originalSchedule,
            pickExercise: (_) async => const ExerciseModel(
              name: 'Extra exercise',
              muscle: 'chest',
              equipment: 'barbell',
              difficulty: 'beginner',
              instructions: '',
            ),
            onComplete: (s) async {
              savedSession = s;
              return true;
            },
          ),
        ),
      );

      // Mark exercise 0 completed
      await t.tap(find.byType(CheckboxListTile).first);
      await t.pump();

      // Modify row 0 actual values
      await t.enterText(find.byType(TextField).at(1), '5'); // sets
      await t.enterText(find.byType(TextField).at(2), '6'); // reps
      await t.enterText(find.byType(TextField).at(3), '90'); // weight
      await t.enterText(find.byType(TextField).at(4), 'Heavy set'); // notes

      // Add extra exercise
      await t.dragUntilVisible(
        find.text('Add Exercise'),
        find.byType(ListView),
        const Offset(0, -250),
      );
      await t.tap(find.text('Add Exercise'));
      await t.pump();

      // Complete workout
      await t.dragUntilVisible(
        find.text('Complete Workout'),
        find.byType(ListView),
        const Offset(0, -250),
      );
      await t.tap(find.text('Complete Workout'));
      await t.pumpAndSettle();
      await t.tap(find.text('Selesaikan'));
      await t.pumpAndSettle();

      expect(savedSession, isNotNull);
      expect(savedSession!.exercises.first.actualSets, 5);
      expect(savedSession!.exercises.first.notes, 'Heavy set');

      // Verify originalSchedule did NOT change in any way
      final snapshotAfter = originalSchedule.toMap();
      expect(snapshotAfter, equals(snapshotBefore));
      expect(originalSchedule.exercises.length, 2);
      expect(originalSchedule.exercises[0].sets, 4);
      expect(originalSchedule.exercises[0].reps, 8);
      expect(originalSchedule.exercises[0].weight, 80);
    },
  );

  testWidgets('unchecked invalid rows are ignored, none completed is denied', (
    t,
  ) async {
    final schedule = WorkoutSchedule(
      id: 'sc',
      name: 'Full Body',
      weekdays: [2],
      exercises: [
        const ScheduleExercise(
          name: 'Valid Ex',
          muscle: '',
          equipment: '',
          sets: 3,
          reps: 10,
        ),
        const ScheduleExercise(
          name: 'Unchecked Ex',
          muscle: '',
          equipment: '',
          sets: 2,
          reps: 8,
        ),
      ],
    );

    WorkoutSession? capturedSession;
    await t.pumpWidget(
      MaterialApp(
        home: ActiveWorkoutSessionPage(
          schedule: schedule,
          onComplete: (s) async {
            capturedSession = s;
            return true;
          },
        ),
      ),
    );

    // Attempt complete without checking anything -> denied
    await t.dragUntilVisible(
      find.text('Complete Workout'),
      find.byType(ListView),
      const Offset(0, -250),
    );
    await t.tap(find.text('Complete Workout'));
    await t.pump();
    expect(
      find.text('Tandai setidaknya satu latihan Completed'),
      findsOneWidget,
    );
    expect(capturedSession, isNull);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();

    // Scroll back to top
    await t.drag(find.byType(ListView), const Offset(0, 500));
    await t.pumpAndSettle();

    // Mark only ex 0 complete
    await t.tap(find.byType(CheckboxListTile).first);
    await t.pump();

    // Corrupt ex 1 (leave unchecked, but enter invalid text)
    await t.dragUntilVisible(
      find.byType(TextField).at(6),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await t.enterText(
      find.byType(TextField).at(6),
      '0',
    ); // invalid sets for unchecked row
    ScaffoldMessenger.of(
      t.element(find.byType(Scaffold).first),
    ).hideCurrentSnackBar();
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, -150));
    await t.pumpAndSettle();

    // Complete workout -> succeeds because unchecked ex 1 is ignored
    await t.dragUntilVisible(
      find.text('Complete Workout'),
      find.byType(ListView),
      const Offset(0, -250),
    );
    await t.tap(find.text('Complete Workout'));
    await t.pumpAndSettle();
    await t.tap(find.text('Selesaikan'));
    await t.pumpAndSettle();

    expect(capturedSession, isNotNull);
    expect(capturedSession!.exercises.length, 1);
    expect(capturedSession!.exercises.single.name, 'Valid Ex');
  });

  testWidgets(
    'safe delete confirmation dialog: cancel retains session, confirm deletes',
    (t) async {
      final repo = InMemoryWorkoutLogRepository();
      final sess = session(DateTime(2026, 10, 20, 10));
      await repo.saveSession('sess-del-1', sess.toMap());

      final controller = WorkoutLogController(repository: repo);
      Get.put(controller);

      await t.pumpWidget(const GetMaterialApp(home: WorkoutLogPage()));
      await t.pumpAndSettle();

      expect(find.text('Leg Day'), findsOneWidget);

      // Tap delete button on session
      await t.tap(find.byIcon(Icons.delete_outline).first);
      await t.pumpAndSettle();

      expect(find.text('Hapus Sesi Latihan?'), findsOneWidget);

      // Tap Batal
      await t.tap(find.text('Batal'));
      await t.pumpAndSettle();

      expect(find.text('Leg Day'), findsOneWidget);
      var list = await repo.watchLogs().first;
      expect(list.length, 1);

      // Tap delete button again and confirm
      await t.tap(find.byIcon(Icons.delete_outline).first);
      await t.pumpAndSettle();
      await t.tap(find.text('Hapus'));
      await t.pumpAndSettle();

      list = await repo.watchLogs().first;
      expect(list, isEmpty);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
    },
  );
}
