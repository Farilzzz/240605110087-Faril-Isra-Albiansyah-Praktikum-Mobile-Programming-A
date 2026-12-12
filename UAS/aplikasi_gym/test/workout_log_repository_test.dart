import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/service/workout_log_repository.dart';

void main() {
  group('WorkoutLogRepository local CRUD', () {
    late InMemoryWorkoutLogRepository repo;

    setUp(() {
      repo = InMemoryWorkoutLogRepository();
    });

    test('newId generates distinct IDs', () {
      final id1 = repo.newId();
      final id2 = repo.newId();
      expect(id1, isNot(id2));
    });

    test('saveSession stores sessions without an account', () async {
      await repo.saveSession('sess-1', {
        'type': 'session',
        'schedule_name': 'Push Day',
      });
      await repo.saveSession('sess-2', {
        'type': 'session',
        'schedule_name': 'Pull Day',
      });

      final listA = await repo.watchLogs().first;
      final listB = await repo.watchLogs().first;

      expect(listA.length, 2);
      expect(
        listB.map((e) => e['schedule_name']),
        containsAll(['Push Day', 'Pull Day']),
      );
    });

    test('addSingleLog, updateSingleLog and deleteLog work properly', () async {
      await repo.addSingleLog({
        'exercise_name': 'Bench Press',
        'sets': 3,
        'reps': 10,
      });
      var logs = await repo.watchLogs().first;
      expect(logs.length, 1);
      final id = logs.first['id'] as String;

      await repo.updateSingleLog(id, {'reps': 12});
      logs = await repo.watchLogs().first;
      expect(logs.first['reps'], 12);

      await repo.deleteLog(id);
      logs = await repo.watchLogs().first;
      expect(logs, isEmpty);
    });
  });
}
