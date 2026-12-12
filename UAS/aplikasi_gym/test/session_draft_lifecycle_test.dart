import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/model/workout_session.dart';
import 'package:aplikasi_gym/model/workout_session_draft.dart';
import 'package:aplikasi_gym/service/workout_log_repository.dart';

void main() {
  test(
    'saveDraft and completion share single stable ID without duplicate documents',
    () async {
      final repo = InMemoryWorkoutLogRepository();
      final stableId = repo.newId();

      final draft = WorkoutSessionDraft(
        sessionId: stableId,
        scheduleName: 'Push Day',
        startTime: DateTime(2026, 10, 20, 9, 0),
        accumulatedSeconds: 60,
        exercises: [
          const DraftExercise(
            name: 'Bench Press',
            completed: false,
            setsRaw: '3',
            repsRaw: '10',
            weightRaw: '60',
            targetSets: 3,
            targetReps: 10,
          ),
        ],
      );

      // Save draft
      await repo.saveDraft(stableId, draft.toMap());

      // Active session should be detectable
      final active = await repo.getActiveSession();
      expect(active, isNotNull);
      expect(active!['id'], stableId);
      expect(active['status'], 'paused');

      var logs = await repo.watchLogs().first;
      expect(logs.length, 1);
      expect(logs.first['id'], stableId);
      expect(logs.first['status'], 'paused');

      // Complete session with same stable ID
      final completedSession = WorkoutSession(
        id: stableId,
        name: 'Push Day',
        start: DateTime(2026, 10, 20, 9, 0),
        end: DateTime(2026, 10, 20, 9, 30),
        exercises: [
          const SessionExercise(
            name: 'Bench Press',
            targetSets: 3,
            targetReps: 10,
            actualSets: 3,
            actualReps: 10,
          ),
        ],
      );

      await repo.saveSession(stableId, completedSession.toMap());

      // Verify no duplicates
      logs = await repo.watchLogs().first;
      expect(logs.length, 1);
      expect(logs.first['id'], stableId);
      expect(logs.first['status'], 'completed');

      // No active session remains
      final noActive = await repo.getActiveSession();
      expect(noActive, isNull);

      // Monotonic: late draft write cannot downgrade completed session
      await repo.saveDraft(stableId, draft.toMap());
      logs = await repo.watchLogs().first;
      expect(logs.length, 1);
      expect(logs.first['status'], 'completed');
    },
  );
}
