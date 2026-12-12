import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:aplikasi_gym/model/schedule.dart';
import 'package:aplikasi_gym/model/workout_session.dart';
import 'package:aplikasi_gym/controller/workout_log_controller.dart';
import 'package:aplikasi_gym/service/workout_log_repository.dart';
import 'package:aplikasi_gym/view/workout/active_workout_session_page.dart';
import 'package:aplikasi_gym/view/workout/workout_session_detail_page.dart';
import 'package:aplikasi_gym/view/workout/workout_log_page.dart';

void main() {
  final schedule = WorkoutSchedule(
    id: 's',
    name: 'Leg Day',
    weekdays: [1],
    exercises: [
      const ScheduleExercise(
        name: 'Squat',
        muscle: '',
        equipment: '',
        sets: 3,
        reps: 10,
      ),
    ],
  );
  final session = WorkoutSession(
    id: 'x',
    name: 'Leg Day',
    start: DateTime(2026, 10, 20, 10),
    end: DateTime(2026, 10, 20, 11),
    exercises: [
      SessionExercise.parse(
        name: 'Squat',
        targetSets: 3,
        targetReps: 10,
        sets: '4',
        reps: '8',
        weight: '20',
        notes: 'Good',
      ),
    ],
  );
  tearDown(() => Get.reset());
  testWidgets('clock resumes accurately and retry freezes completed payload', (
    t,
  ) async {
    var now = DateTime(2026, 10, 20, 10);
    final submitted = <WorkoutSession>[];
    await t.pumpWidget(
      MaterialApp(
        home: ActiveWorkoutSessionPage(
          schedule: schedule,
          clock: () => now,
          onComplete: (s) async {
            submitted.add(s);
            return false;
          },
        ),
      ),
    );
    now = now.add(const Duration(seconds: 35));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Elapsed: 0 min 35 sec'), findsOneWidget);
    await t.tap(find.byType(CheckboxListTile));
    await t.pump();
    await t.tap(find.text('Complete Workout'));
    await t.pumpAndSettle();
    await t.tap(find.text('Selesaikan'));
    await t.pump();
    now = now.add(const Duration(minutes: 5));
    await t.pump(const Duration(seconds: 5));
    await t.tap(find.text('Complete Workout'));
    await t.pump();
    expect(submitted.length, 2);
    expect(submitted.last.end, submitted.first.end);
    expect(submitted.last.duration.inSeconds, 35);
    expect(identical(submitted.first, submitted.last), true);
    expect(t.widget<TextField>(find.byType(TextField).first).enabled, false);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('history header fits narrow width', (t) async {
    t.view.physicalSize = const Size(320, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    Get.put(WorkoutLogController(repository: InMemoryWorkoutLogRepository()));
    await t.pumpWidget(const GetMaterialApp(home: WorkoutLogPage()));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
  testWidgets('active validates and marks exercise complete', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: ActiveWorkoutSessionPage(
          schedule: schedule,
          onComplete: (_) async => false,
        ),
      ),
    );
    expect(find.text('Target: 3 × 10'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsOneWidget);
    await t.tap(find.byType(CheckboxListTile));
    await t.pump();
    await t.enterText(find.byType(TextField).at(1), '0');
    await t.tap(find.text('Complete Workout'));
    await t.pump();
    expect(find.textContaining('Sets harus'), findsOneWidget);
  });
  testWidgets('detail shows target actual duration and notes', (t) async {
    await t.pumpWidget(
      MaterialApp(home: WorkoutSessionDetailPage(session: session)),
    );
    expect(find.text('Duration: 60 min 00 sec'), findsOneWidget);
    expect(find.text('Notes: Good'), findsOneWidget);
    expect(find.textContaining('Actual: 4'), findsOneWidget);
  });
  testWidgets('history mixes manual logs sessions and metrics', (t) async {
    final repo = InMemoryWorkoutLogRepository();
    await repo.addSingleLog({
      'exercise_name': 'Push-up',
      'sets': 2,
      'reps': 10,
      'weight_kg': 0,
    });
    await repo.saveSession('x', session.toMap());
    Get.put(WorkoutLogController(repository: repo));
    await t.pumpWidget(const GetMaterialApp(home: WorkoutLogPage()));
    await t.pumpAndSettle();
    expect(find.text('Leg Day'), findsOneWidget);
    expect(find.text('Push-up'), findsOneWidget);
    expect(find.text('Manual Log'), findsOneWidget);
  });
}
