import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/model/workout_session_draft.dart';

void main() {
  test(
    'WorkoutSessionDraft preserves invalid raw strings, toggles, notes, and duration',
    () {
      final draft = WorkoutSessionDraft(
        sessionId: 'session_123',
        scheduleId: 'sched_456',
        scheduleName: 'Legs & Core',
        startTime: DateTime(2026, 10, 20, 10, 0, 0),
        accumulatedSeconds: 125,
        pausedAt: DateTime(2026, 10, 20, 10, 2, 5),
        status: 'paused',
        metadata: {'app_version': '1.0.0'},
        exercises: [
          const DraftExercise(
            name: 'Squat',
            completed: true,
            setsRaw: 'invalid_sets',
            repsRaw: '-5',
            weightRaw: 'not_a_weight',
            notes: 'Felt heavy',
            targetSets: 4,
            targetReps: 8,
            targetWeight: 100.0,
            muscle: 'quadriceps',
            equipment: 'barbell',
          ),
        ],
      );

      final map = draft.toMap();
      expect(map['type'], 'session');
      expect(map['status'], 'paused');
      expect(map['schedule_name'], 'Legs & Core');
      expect(map['accumulated_seconds'], 125);
      expect(map['exercises'][0]['sets_raw'], 'invalid_sets');
      expect(map['exercises'][0]['completed'], true);

      final restored = WorkoutSessionDraft.fromMap('session_123', map);
      expect(restored.sessionId, 'session_123');
      expect(restored.scheduleName, 'Legs & Core');
      expect(restored.accumulatedSeconds, 125);
      expect(restored.exercises.first.setsRaw, 'invalid_sets');
      expect(restored.exercises.first.repsRaw, '-5');
      expect(restored.exercises.first.weightRaw, 'not_a_weight');
      expect(restored.exercises.first.completed, true);
      expect(restored.exercises.first.notes, 'Felt heavy');
      expect(restored.status, 'paused');
    },
  );
}
