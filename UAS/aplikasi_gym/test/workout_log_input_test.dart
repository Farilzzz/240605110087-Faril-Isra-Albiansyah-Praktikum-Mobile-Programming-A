import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/model/workout_log_input.dart';

void main() {
  group('WorkoutLogInput validation', () {
    test(
      'accepts positive integer sets and reps and nonnegative decimal weight',
      () {
        final input = WorkoutLogInput.parse(
          exerciseName: 'Squat',
          setsText: '3',
          repsText: '8',
          weightText: '42.5',
        );
        expect(input.exerciseName, 'Squat');
        expect(input.sets, 3);
        expect(input.reps, 8);
        expect(input.weightKg, 42.5);
      },
    );

    test('accepts zero weight for bodyweight exercise', () {
      final input = WorkoutLogInput.parse(
        exerciseName: 'Pull-up',
        setsText: '1',
        repsText: '1',
        weightText: '0',
      );
      expect(input.weightKg, 0);
    });

    for (final value in ['', '0', '-2', '2.5', 'abc']) {
      test('rejects invalid sets: $value', () {
        expect(
          () => WorkoutLogInput.parse(
            exerciseName: 'Squat',
            setsText: value,
            repsText: '8',
            weightText: '20',
          ),
          throwsFormatException,
        );
      });
      test('rejects invalid reps: $value', () {
        expect(
          () => WorkoutLogInput.parse(
            exerciseName: 'Squat',
            setsText: '3',
            repsText: value,
            weightText: '20',
          ),
          throwsFormatException,
        );
      });
    }

    for (final value in ['', '-0.1', 'NaN', 'Infinity', 'abc']) {
      test('rejects invalid weight: $value', () {
        expect(
          () => WorkoutLogInput.parse(
            exerciseName: 'Squat',
            setsText: '3',
            repsText: '8',
            weightText: value,
          ),
          throwsFormatException,
        );
      });
    }

    test('rejects empty exercise name', () {
      expect(
        () => WorkoutLogInput.parse(
          exerciseName: '  ',
          setsText: '3',
          repsText: '8',
          weightText: '20',
        ),
        throwsFormatException,
      );
    });
  });
}
