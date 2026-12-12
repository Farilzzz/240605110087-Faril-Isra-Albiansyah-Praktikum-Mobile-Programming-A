import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/service/workout_log_repository.dart';

void main() {
  test('legacy completed session is terminal against late draft', () async {
    final repo = InMemoryWorkoutLogRepository();
    await repo.saveSession('stable', {
      'type': 'session',
      'schedule_name': 'Original',
    });
    await repo.saveSession('stable', {'type': 'session', 'status': 'paused'});
    final logs = await repo.watchLogs().first;
    expect(logs.single['schedule_name'], 'Original');
    expect(logs.single['status'], isNull);
  });
}
