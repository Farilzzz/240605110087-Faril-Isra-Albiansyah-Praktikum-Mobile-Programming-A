import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/model/schedule.dart';
import 'package:aplikasi_gym/view/workout/active_workout_session_page.dart';

void main() {
  testWidgets('completion requires summary consent and guards repeated taps', (
    t,
  ) async {
    var writes = 0;
    await t.pumpWidget(
      MaterialApp(
        home: ActiveWorkoutSessionPage(
          schedule: WorkoutSchedule(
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
          ),
          onComplete: (_) async {
            writes++;
            return false;
          },
        ),
      ),
    );
    await t.tap(find.byType(CheckboxListTile));
    await t.pump();
    await t.tap(find.text('Complete Workout'));
    await t.pumpAndSettle();
    expect(writes, 0);
    expect(find.text('Selesaikan latihan?'), findsOneWidget);
    expect(find.textContaining('Leg Day'), findsWidgets);
    await t.tap(find.text('Batal'));
    await t.pumpAndSettle();
    expect(writes, 0);
    await t.tap(find.text('Complete Workout'));
    await t.pumpAndSettle();
    await t.tap(find.text('Selesaikan'));
    await t.pumpAndSettle();
    expect(writes, 1);
    await t.pumpWidget(const SizedBox());
  });
}
