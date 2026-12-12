import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/model/exercise_model.dart';

void main() {
  test('OSS instruction arrays preserve ordered instructions and GIF', () {
    final exercise = ExerciseModel.fromJson({
      'exerciseId': '01qpYSe',
      'name': 'upward facing dog',
      'targetMuscles': ['erector spinae'],
      'equipments': ['bodyweight'],
      'instructions': ['First step', 'Second step'],
      'gifUrl': 'https://static.exercisedb.dev/media/01qpYSe.gif',
    });
    expect(exercise.instructions, 'First step\nSecond step');
    expect(exercise.muscle, 'erector spinae');
    expect(exercise.images, [
      'https://static.exercisedb.dev/media/01qpYSe.gif',
    ]);
  });
}
