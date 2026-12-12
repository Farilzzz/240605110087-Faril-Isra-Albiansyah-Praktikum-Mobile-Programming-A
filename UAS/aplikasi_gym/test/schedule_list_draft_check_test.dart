import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:aplikasi_gym/controller/schedule_controller.dart';
import 'package:aplikasi_gym/controller/workout_log_controller.dart';
import 'package:aplikasi_gym/model/schedule.dart';
import 'package:aplikasi_gym/model/workout_session_draft.dart';
import 'package:aplikasi_gym/service/schedule_repository.dart';
import 'package:aplikasi_gym/service/workout_log_repository.dart';
import 'package:aplikasi_gym/view/schedule/schedule_list_page.dart';

void main() {
  tearDown(() {
    Get.reset();
  });

  testWidgets(
    'ScheduleListPage start workout detects existing active draft and prompts resume/discard',
    (t) async {
      final schedRepo = InMemoryScheduleRepository();
      final logRepo = InMemoryWorkoutLogRepository();

      final sched = WorkoutSchedule(
        id: 'sched_list_1',
        name: 'Full Body',
        weekdays: [1],
        exercises: const [
          ScheduleExercise(
            name: 'Pull Up',
            muscle: 'back',
            equipment: 'body weight',
            sets: 3,
            reps: 8,
          ),
        ],
      );
      await schedRepo.save(sched);

      // Save active draft
      final draft = WorkoutSessionDraft(
        sessionId: 'draft_sess_fb',
        scheduleId: 'old_sched',
        scheduleName: 'Arms Blast',
        startTime: DateTime.now().subtract(const Duration(minutes: 5)),
        accumulatedSeconds: 80,
        exercises: const [
          DraftExercise(
            name: 'Bicep Curl',
            completed: false,
            setsRaw: '3',
            repsRaw: '12',
            weightRaw: '15',
            targetSets: 3,
            targetReps: 12,
          ),
        ],
      );
      await logRepo.saveDraft(draft.sessionId, draft.toMap());

      final schedController = ScheduleController(repository: schedRepo);
      schedController.retry();

      final logController = WorkoutLogController(repository: logRepo);
      Get.put<WorkoutLogController>(logController);

      await t.pumpWidget(
        MaterialApp(home: ScheduleListPage(controller: schedController)),
      );
      await t.pumpAndSettle();

      // Tap "Start Workout" on ScheduleListPage
      await t.tap(find.byKey(Key('start-workout-${sched.id}')));
      await t.pumpAndSettle();

      // Verify draft detection prompt appears
      expect(find.text('Sesi Latihan Tertunda'), findsOneWidget);
      expect(find.textContaining('Arms Blast'), findsWidgets);
      expect(find.text('Lanjutkan Sesi Lama'), findsOneWidget);
      expect(find.text('Buang & Mulai Baru'), findsOneWidget);
    },
  );
}
