import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:aplikasi_gym/controller/schedule_controller.dart';
import 'package:aplikasi_gym/controller/workout_log_controller.dart';
import 'package:aplikasi_gym/model/schedule.dart';
import 'package:aplikasi_gym/model/workout_session.dart';
import 'package:aplikasi_gym/service/schedule_repository.dart';
import 'package:aplikasi_gym/service/workout_log_repository.dart';
import 'package:aplikasi_gym/view/schedule/schedule_list_page.dart';
import 'package:aplikasi_gym/view/home/today_schedule_widget.dart';
import 'package:aplikasi_gym/view/workout/workout_log_page.dart';

class FailingScheduleRepository extends InMemoryScheduleRepository {
  bool fail = false;
  @override
  Future<void> delete(String id) async {
    if (fail) throw StateError('delete failed');
    await super.delete(id);
  }
}

void main() {
  tearDown(Get.reset);
  test(
    'draft lookup isolates matching unfinished sessions and selective discard',
    () async {
      final repo = InMemoryWorkoutLogRepository();
      await repo.saveDraft('a', {
        'schedule_id': 'schedule-a',
        'schedule_name': 'A',
      });
      await repo.saveDraft('b', {
        'schedule_id': 'schedule-b',
        'schedule_name': 'B',
      });
      await repo.saveSession('complete', {
        'schedule_id': 'schedule-a',
        'status': 'completed',
      });
      expect(
        (await repo.getDraftsForSchedule('schedule-a')).map((e) => e['id']),
        ['a'],
      );
      await repo.discardDraft('a');
      expect(await repo.getDraftsForSchedule('schedule-a'), isEmpty);
      expect((await repo.getActiveSession())?['id'], 'b');
      expect(
        (await repo.watchLogs().first).any((e) => e['id'] == 'complete'),
        isTrue,
      );
    },
  );

  testWidgets('deletion offers keep and kept draft survives missing schedule', (
    t,
  ) async {
    final schedules = InMemoryScheduleRepository();
    final logs = InMemoryWorkoutLogRepository();
    await schedules.save(
      WorkoutSchedule(
        id: 'one',
        name: 'Leg Day',
        weekdays: [1],
        exercises: [
          ScheduleExercise(
            name: 'Squat',
            muscle: 'legs',
            equipment: 'barbell',
            sets: 3,
            reps: 8,
          ),
        ],
      ),
    );
    await logs.saveDraft('draft', {
      'schedule_id': 'one',
      'schedule_name': 'Leg Day',
    });
    final controller = ScheduleController(repository: schedules)..load();
    await t.pumpWidget(
      MaterialApp(
        home: ScheduleListPage(controller: controller, logRepository: logs),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Hapus jadwal'));
    await t.pumpAndSettle();
    expect(find.text('Simpan Draft'), findsOneWidget);
    await t.tap(find.text('Simpan Draft'));
    await t.pumpAndSettle();
    expect(await schedules.watch().first, isEmpty);
    expect((await logs.getActiveSession())?['id'], 'draft');
    controller.dispose();
  });

  testWidgets('deletion cancellation leaves schedule and draft intact', (
    t,
  ) async {
    final schedules = InMemoryScheduleRepository();
    final logs = InMemoryWorkoutLogRepository();
    await schedules.save(
      WorkoutSchedule(
        id: 'one',
        name: 'Leg Day',
        weekdays: [1],
        exercises: [
          ScheduleExercise(
            name: 'Squat',
            muscle: 'legs',
            equipment: 'barbell',
            sets: 3,
            reps: 8,
          ),
        ],
      ),
    );
    await logs.saveDraft('draft', {'schedule_id': 'one'});
    final controller = ScheduleController(repository: schedules)..load();
    await t.pumpWidget(
      MaterialApp(
        home: ScheduleListPage(controller: controller, logRepository: logs),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Hapus jadwal'));
    await t.pumpAndSettle();
    await t.tap(find.text('Batal'));
    await t.pumpAndSettle();
    expect(await schedules.watch().first, hasLength(1));
    expect((await logs.getActiveSession())?['id'], 'draft');
    controller.dispose();
  });

  testWidgets('delete failure does not discard draft', (t) async {
    final schedules = FailingScheduleRepository()..fail = true;
    final logs = InMemoryWorkoutLogRepository();
    await schedules.save(
      WorkoutSchedule(
        id: 'one',
        name: 'Leg Day',
        weekdays: [1],
        exercises: [
          ScheduleExercise(
            name: 'Squat',
            muscle: 'legs',
            equipment: 'barbell',
            sets: 3,
            reps: 8,
          ),
        ],
      ),
    );
    await logs.saveDraft('draft', {'schedule_id': 'one'});
    final controller = ScheduleController(repository: schedules)..load();
    await t.pumpWidget(
      MaterialApp(
        home: ScheduleListPage(controller: controller, logRepository: logs),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Hapus jadwal'));
    await t.pumpAndSettle();
    await t.tap(find.text('Buang Draft & Hapus'));
    await t.pumpAndSettle();
    expect(await schedules.watch().first, hasLength(1));
    expect((await logs.getActiveSession())?['id'], 'draft');
    controller.dispose();
  });

  testWidgets(
    'successful discard removes matching draft and preserves completed record',
    (t) async {
      final schedules = InMemoryScheduleRepository();
      final logs = InMemoryWorkoutLogRepository();
      await schedules.save(
        WorkoutSchedule(
          id: 'one',
          name: 'Leg Day',
          weekdays: [1],
          exercises: [
            ScheduleExercise(
              name: 'Squat',
              muscle: 'legs',
              equipment: 'barbell',
              sets: 3,
              reps: 8,
            ),
          ],
        ),
      );
      await logs.saveDraft('draft', {'schedule_id': 'one'});
      await logs.saveSession('finished', {
        'schedule_id': 'one',
        'status': 'completed',
      });
      final controller = ScheduleController(repository: schedules)..load();
      await t.pumpWidget(
        MaterialApp(
          home: ScheduleListPage(controller: controller, logRepository: logs),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Hapus jadwal'));
      await t.pumpAndSettle();
      await t.tap(find.text('Buang Draft & Hapus'));
      await t.pumpAndSettle();
      expect(await logs.getActiveSession(), isNull);
      expect((await logs.watchLogs().first).map((e) => e['id']), ['finished']);
      controller.dispose();
    },
  );

  testWidgets('Home reloads draft after returning from schedule list', (
    t,
  ) async {
    final logs = InMemoryWorkoutLogRepository();
    final controller = ScheduleController(
      repository: InMemoryScheduleRepository(),
    )..load();
    Get.put(WorkoutLogController(repository: logs));
    await t.pumpWidget(
      GetMaterialApp(
        home: Scaffold(body: TodayScheduleWidget(controller: controller)),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('schedule-shortcut-card')));
    await t.pumpAndSettle();
    await logs.saveDraft('returning', {
      'schedule_id': 'deleted',
      'schedule_name': 'Returning orphan',
    });
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.byKey(const Key('resume-draft-returning')), findsOneWidget);
    controller.dispose();
  });

  testWidgets('Home reloads newly orphaned draft when app resumes', (t) async {
    final logs = InMemoryWorkoutLogRepository();
    final controller = ScheduleController(
      repository: InMemoryScheduleRepository(),
    )..load();
    Get.put(WorkoutLogController(repository: logs));
    await t.pumpWidget(
      GetMaterialApp(
        home: Scaffold(body: TodayScheduleWidget(controller: controller)),
      ),
    );
    await t.pumpAndSettle();
    await logs.saveDraft('late', {
      'schedule_id': 'deleted',
      'schedule_name': 'Late orphan',
    });
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('resume-draft-late')), findsOneWidget);
    controller.dispose();
  });

  testWidgets('all legacy orphan drafts have independent Home actions', (
    t,
  ) async {
    final logs = InMemoryWorkoutLogRepository();
    for (final id in ['first', 'second']) {
      await logs.saveDraft(id, {
        'schedule_id': 'deleted-schedule',
        'schedule_name': 'Legacy $id',
        'exercises': [
          {
            'exercise_name': 'Squat',
            'target_sets': 3,
            'target_reps': 8,
            'sets_raw': '2',
            'reps_raw': '7',
          },
        ],
      });
    }
    final controller = ScheduleController(
      repository: InMemoryScheduleRepository(),
    )..load();
    Get.put(WorkoutLogController(repository: logs));
    await t.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TodayScheduleWidget(controller: controller),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('Legacy first'), findsOneWidget);
    expect(find.textContaining('Legacy second'), findsOneWidget);
    expect(find.byKey(const Key('resume-draft-first')), findsOneWidget);
    expect(find.byKey(const Key('discard-draft-second')), findsOneWidget);
    await t.tap(find.byKey(const Key('discard-draft-second')));
    await t.pumpAndSettle();
    await t.tap(find.text('Buang').last);
    await t.pumpAndSettle();
    expect(find.textContaining('Legacy first'), findsOneWidget);
    expect(find.textContaining('Legacy second'), findsNothing);
    expect(
      (await logs.getDraftsForSchedule('deleted-schedule')).map((e) => e['id']),
      ['first'],
    );
    controller.dispose();
  });

  testWidgets(
    'History excludes draft and planned rows but retains completed and manual',
    (t) async {
      final logs = InMemoryWorkoutLogRepository();
      await logs.saveDraft('draft', {
        'schedule_name': 'Draft Unique',
        'schedule_id': 'orphan',
      });
      await logs.saveSession(
        'finished',
        WorkoutSession(
          id: 'finished',
          name: 'Finished Unique',
          start: DateTime.now().subtract(const Duration(minutes: 10)),
          end: DateTime.now(),
          exercises: const [
            SessionExercise(
              name: 'Squat',
              targetSets: 3,
              targetReps: 8,
              actualSets: 3,
              actualReps: 8,
            ),
          ],
        ).toMap(),
      );
      await logs.addSingleLog({
        'exercise_name': 'Manual Unique',
        'sets': 1,
        'reps': 1,
      });
      Get.put(WorkoutLogController(repository: logs));
      await t.pumpWidget(const GetMaterialApp(home: WorkoutLogPage()));
      await t.pumpAndSettle();
      expect(find.text('Draft Unique'), findsNothing);
      expect(find.text('Finished Unique'), findsOneWidget);
      expect(find.text('Manual Unique'), findsOneWidget);
    },
  );
}
