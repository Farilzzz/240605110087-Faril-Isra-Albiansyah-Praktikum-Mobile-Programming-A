import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/controller/schedule_controller.dart';

import 'package:aplikasi_gym/model/schedule.dart';
import 'package:aplikasi_gym/service/schedule_repository.dart';
import 'package:aplikasi_gym/view/home/today_schedule_widget.dart';

class TestRepo implements ScheduleRepository {
  final List<WorkoutSchedule> items;
  TestRepo(this.items);
  @override
  String newId() => 'id1';
  @override
  Stream<List<WorkoutSchedule>> watch() => Stream.value(items);
  @override
  Future<void> save(WorkoutSchedule s) async {}
  @override
  Future<void> delete(String id) async {}
}

void main() {
  testWidgets('TodayScheduleWidget opens ScheduleListPage on shortcut tap', (
    tester,
  ) async {
    final schedule = WorkoutSchedule(
      id: 'today',
      name: 'Leg Day Plan',
      weekdays: [DateTime.now().weekday],
      exercises: [
        ScheduleExercise.parse(
          name: 'Squat',
          muscle: 'quadriceps',
          equipment: 'barbell',
          sets: '3',
          reps: '10',
          weight: '100',
        ),
      ],
    );
    final repo = TestRepo([schedule]);
    final controller = ScheduleController(repository: repo)..retry();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TodayScheduleWidget(controller: controller)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Today's Workout"), findsOneWidget);
    expect(find.text('Leg Day Plan'), findsOneWidget);
    expect(find.text('My Workout Schedule'), findsOneWidget);

    await tester.tap(find.byKey(const Key('schedule-shortcut-card')));
    await tester.pumpAndSettle();

    expect(find.text('Buat Jadwal'), findsOneWidget);
    expect(find.text('Leg Day Plan'), findsWidgets);

    controller.dispose();
  });
  testWidgets('renders today schedule and dark cyan shortcut', (tester) async {
    DateTime mockNow = DateTime(2026, 10, 19); // Monday = 1
    final mondayPlan = WorkoutSchedule(
      id: 'today',
      name: 'Today plan',
      weekdays: [1],
      exercises: [
        ScheduleExercise.parse(
          name: 'Deadlift',
          muscle: 'back',
          equipment: 'barbell',
          sets: '3',
          reps: '8',
          weight: '',
        ),
      ],
    );
    final repo = TestRepo([mondayPlan]);
    final controller = ScheduleController(repository: repo)..retry();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TodayScheduleWidget(controller: controller, now: () => mockNow),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Today's Workout"), findsOneWidget);
    expect(find.text('Today plan'), findsOneWidget);
    expect(find.text('My Workout Schedule'), findsOneWidget);

    final shortcutFinder = find.byKey(const Key('schedule-shortcut-card'));
    expect(shortcutFinder, findsOneWidget);
    final container = tester.widget<Container>(shortcutFinder);
    final decoration = container.decoration as BoxDecoration;
    expect(decoration.color, const Color(0xFF004D40)); // Dark cyan

    controller.dispose();
  });

  testWidgets('refreshes schedule on resume and day boundary', (tester) async {
    DateTime mockNow = DateTime(2026, 10, 19); // Monday = 1
    final mondayPlan = WorkoutSchedule(
      id: 'mon',
      name: 'Monday Push',
      weekdays: [1],
      exercises: [
        ScheduleExercise.parse(
          name: 'Bench',
          muscle: 'chest',
          equipment: 'barbell',
          sets: '3',
          reps: '10',
          weight: '',
        ),
      ],
    );
    final tuesdayPlan = WorkoutSchedule(
      id: 'tue',
      name: 'Tuesday Pull',
      weekdays: [2],
      exercises: [
        ScheduleExercise.parse(
          name: 'Row',
          muscle: 'back',
          equipment: 'barbell',
          sets: '3',
          reps: '10',
          weight: '',
        ),
      ],
    );
    final repo = TestRepo([mondayPlan, tuesdayPlan]);
    final controller = ScheduleController(repository: repo)..retry();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TodayScheduleWidget(controller: controller, now: () => mockNow),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Monday Push'), findsOneWidget);
    expect(find.text('Tuesday Pull'), findsNothing);

    // Cross day boundary to Tuesday
    mockNow = DateTime(2026, 10, 20); // Tuesday = 2
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('Monday Push'), findsNothing);
    expect(find.text('Tuesday Pull'), findsOneWidget);

    controller.dispose();
  });
}
