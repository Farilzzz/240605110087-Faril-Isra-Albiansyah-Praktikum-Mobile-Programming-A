import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/model/workout_session.dart';

void main() {
  test('SessionExercise retains picker muscle and equipment metadata', () {
    final exercise = SessionExercise.parse(
      name: 'Cable Row',
      muscle: 'middle_back',
      equipment: 'cable',
      targetSets: 3,
      targetReps: 10,
      sets: '3',
      reps: '10',
      weight: '',
    );
    expect(exercise.toMap()['muscle'], 'middle_back');
    expect(exercise.toMap()['equipment'], 'cable');
  });
  for (final bad in ['0', '-1', '1.2', 'abc', '']) {
    test('reject invalid actual sets $bad', () {
      expect(
        () => SessionExercise.parse(
          name: 'X',
          targetSets: 1,
          targetReps: 1,
          sets: bad,
          reps: '1',
          weight: '',
        ),
        throwsFormatException,
      );
    });
  }
  test(
    'week starts Monday and excludes future records while preserving manual counts',
    () {
      final now = DateTime(2026, 10, 20, 12);
      final logs = <Map<String, dynamic>>[
        {'exercise_name': 'manual'},
        for (final d in [
          DateTime(2026, 10, 18),
          DateTime(2026, 10, 19),
          DateTime(2026, 10, 21),
        ])
          {
            'type': 'session',
            'completed_at': d.toIso8601String(),
            'exercises': [{}, {}],
          },
      ];
      final p = WorkoutProgress.calculate(logs, now);
      expect(p.completedSessions, 3);
      expect(p.sessionsThisWeek, 1);
      expect(p.loggedExercises, 7);
    },
  );
  test('session round trips target actual notes and timestamps', () {
    final exercise = SessionExercise.parse(
      name: 'Squat',
      targetSets: 3,
      targetReps: 10,
      targetWeight: 20,
      sets: '4',
      reps: '8',
      weight: '25',
      notes: 'Good',
    );
    final session = WorkoutSession(
      id: 'stable',
      scheduleId: 's',
      name: 'Legs',
      start: DateTime(2026, 10, 20, 9),
      end: DateTime(2026, 10, 20, 10),
      exercises: [exercise],
    );
    final map = session.toMap();
    expect(map['type'], 'session');
    expect(map['created_at'], isA<String>());
    final copy = WorkoutSession.fromMap('stable', map);
    expect(copy.exercises.single.actualSets, 4);
    expect(copy.exercises.single.notes, 'Good');
    expect(copy.exercises.single.targetWeight, 20);
    expect(copy.duration.inMinutes, 60);
    expect(copy.totalReps, 32);
  });
}
