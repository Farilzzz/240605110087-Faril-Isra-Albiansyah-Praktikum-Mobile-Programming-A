import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/model/workout_session.dart';
import 'package:aplikasi_gym/service/workout_log_repository.dart';

void main() {
  test(
    'drafts excluded, historical missing status and manual logs retained',
    () {
      final p = WorkoutProgress.calculate([
        {
          'type': 'session',
          'status': 'paused',
          'exercises': [{}],
        },
        {
          'type': 'session',
          'status': 'in_progress',
          'exercises': [{}],
        },
        {
          'type': 'session',
          'exercises': [{}],
        },
        {'exercise_name': 'Manual'},
      ], DateTime(2026));
      expect(p.completedSessions, 1);
      expect(p.loggedExercises, 2);
    },
  );
  test('terminal session cannot be downgraded by late draft write', () async {
    final r = InMemoryWorkoutLogRepository();
    await r.saveSession('stable', {'type': 'session', 'status': 'completed'});
    await r.saveSession('stable', {'type': 'session', 'status': 'paused'});
    expect((await r.watchLogs().first).single['status'], 'completed');
    expect(await r.watchLogs().first, hasLength(1));
  });
}
