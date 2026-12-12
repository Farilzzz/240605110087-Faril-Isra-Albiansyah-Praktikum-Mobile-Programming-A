import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/controller/workout_log_controller.dart';
import 'package:aplikasi_gym/model/workout_session.dart';
import 'package:aplikasi_gym/service/workout_log_repository.dart';

void main() {
  group('WorkoutLogController', () {
    late InMemoryWorkoutLogRepository repo;
    late WorkoutLogController controller;

    setUp(() {
      repo = InMemoryWorkoutLogRepository();
      controller = WorkoutLogController(repository: repo);
    });

    tearDown(() {
      controller.onClose();
    });

    test('fetches logs for local storage and updates logList', () async {
      await repo.saveSession('s-1', {
        'type': 'session',
        'schedule_name': 'Morning Yoga',
      });
      controller.fetchLogs();
      await Future.delayed(const Duration(milliseconds: 50));
      expect(controller.logList.length, 1);
      expect(controller.logList.first['schedule_name'], 'Morning Yoga');
    });

    test('saves sessions without an owner', () async {
      final s = WorkoutSession(
        id: 'stable',
        name: 'X',
        start: DateTime(2026),
        end: DateTime(2026),
        exercises: [
          SessionExercise.parse(
            name: 'X',
            targetSets: 1,
            targetReps: 1,
            sets: '1',
            reps: '1',
            weight: '',
          ),
        ],
      );
      expect(await controller.saveSession(s), true);
      expect(await repo.watchLogs().first, hasLength(1));
    });
    test('saveSession writes to local storage with stable id', () async {
      final session = WorkoutSession(
        id: '',
        name: 'Leg Day',
        start: DateTime(2026, 10, 20, 10, 0),
        end: DateTime(2026, 10, 20, 11, 0),
        exercises: [
          SessionExercise.parse(
            name: 'Squat',
            targetSets: 3,
            targetReps: 10,
            sets: '3',
            reps: '10',
            weight: '60',
          ),
        ],
      );

      final success = await controller.saveSession(session);
      expect(success, isTrue);

      final logs = await repo.watchLogs().first;
      expect(logs.length, 1);
      expect(logs.first['type'], 'session');
      expect(logs.first['schedule_name'], 'Leg Day');
      expect(logs.first['id'], startsWith('log_'));
    });
  });
}
