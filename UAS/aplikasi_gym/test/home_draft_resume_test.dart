import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:aplikasi_gym/controller/schedule_controller.dart';
import 'package:aplikasi_gym/controller/workout_log_controller.dart';
import 'package:aplikasi_gym/model/schedule.dart';
import 'package:aplikasi_gym/model/workout_session_draft.dart';
import 'package:aplikasi_gym/service/schedule_repository.dart';
import 'package:aplikasi_gym/service/workout_log_repository.dart';
import 'package:aplikasi_gym/view/home/today_schedule_widget.dart';

void main() {
  tearDown(() {
    Get.reset();
  });

  testWidgets(
    'Home detects active draft: displays draft card and prompts resume/discard when starting new workout',
    (t) async {
      final schedRepo = InMemoryScheduleRepository();
      final logRepo = InMemoryWorkoutLogRepository();

      final sched1 = WorkoutSchedule(
        id: 'sched_1',
        name: 'Chest Day',
        weekdays: [DateTime.now().weekday],
        exercises: const [
          ScheduleExercise(
            name: 'Bench Press',
            muscle: 'chest',
            equipment: 'barbell',
            sets: 3,
            reps: 10,
          ),
        ],
      );
      await schedRepo.save(sched1);

      // Create an active draft session in repo
      final draft = WorkoutSessionDraft(
        sessionId: 'draft_sess_1',
        scheduleId: 'sched_old',
        scheduleName: 'Old Leg Day',
        startTime: DateTime.now().subtract(const Duration(minutes: 10)),
        accumulatedSeconds: 150,
        exercises: const [
          DraftExercise(
            name: 'Squat',
            completed: true,
            setsRaw: '3',
            repsRaw: '10',
            weightRaw: '80',
            targetSets: 3,
            targetReps: 10,
          ),
        ],
      );
      await logRepo.saveDraft(draft.sessionId, draft.toMap());

      final schedController = ScheduleController(repository: schedRepo);
      schedController.retry();

      final logController = WorkoutLogController(repository: logRepo);
      Get.put<WorkoutLogController>(logController);

      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: TodayScheduleWidget(controller: schedController),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();

      // 1. Accessible active draft card is displayed
      expect(find.byKey(const Key('draft-card-draft_sess_1')), findsOneWidget);
      expect(find.textContaining('Old Leg Day'), findsWidgets);
      expect(find.text('Lanjutkan'), findsOneWidget);
      expect(find.text('Buang'), findsOneWidget);

      // 2. Tapping "Start Workout" on today's schedule detects existing draft and prompts resume/discard
      await t.tap(find.byKey(Key('today-start-${sched1.id}')));
      await t.pumpAndSettle();

      expect(find.text('Sesi Latihan Tertunda'), findsOneWidget);
      expect(find.textContaining('Old Leg Day'), findsWidgets);
      expect(find.text('Lanjutkan Sesi Lama'), findsOneWidget);
      expect(find.text('Buang & Mulai Baru'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
    },
  );
}
