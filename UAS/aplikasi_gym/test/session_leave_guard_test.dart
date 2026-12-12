import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/model/schedule.dart';
import 'package:aplikasi_gym/model/workout_session_draft.dart';
import 'package:aplikasi_gym/view/workout/active_workout_session_page.dart';

void main() {
  testWidgets(
    'Leave guard shows 3 choices, fails to exit on draft save failure, and exits on success',
    (t) async {
      bool draftSaveShouldSucceed = false;
      int draftSaveCalls = 0;
      WorkoutSessionDraft? savedDraft;

      final schedule = WorkoutSchedule(
        id: 'sched_1',
        name: 'Chest & Back',
        weekdays: [1],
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

      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => Navigator.push(
                  ctx,
                  MaterialPageRoute(
                    builder: (_) => ActiveWorkoutSessionPage(
                      schedule: schedule,
                      onComplete: (_) async => true,
                      onSaveDraft: (draft) async {
                        draftSaveCalls++;
                        savedDraft = draft;
                        return draftSaveShouldSucceed;
                      },
                    ),
                  ),
                ),
                child: const Text('Open Session'),
              ),
            ),
          ),
        ),
      );

      // Open session
      await t.tap(find.text('Open Session'));
      await t.pumpAndSettle();
      expect(find.text('Chest & Back'), findsOneWidget);

      // Tap Back button in AppBar
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();

      // Verify 3 options exist
      expect(find.text('Lanjutkan Latihan'), findsOneWidget);
      expect(find.text('Simpan sebagai Draft'), findsOneWidget);
      expect(find.text('Buang Sesi'), findsOneWidget);

      // Option 1: "Lanjutkan Latihan" stays on page
      await t.tap(find.text('Lanjutkan Latihan'));
      await t.pumpAndSettle();
      expect(find.text('Chest & Back'), findsOneWidget);
      expect(find.text('Lanjutkan Latihan'), findsNothing);

      // Tap Back again, choose "Simpan sebagai Draft" with failure
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      await t.tap(find.text('Simpan sebagai Draft'));
      await t.pumpAndSettle();

      expect(draftSaveCalls, 1);
      // Page did NOT exit because draft save failed!
      expect(find.text('Chest & Back'), findsOneWidget);

      // Now draft save succeeds
      draftSaveShouldSucceed = true;
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      await t.tap(find.text('Simpan sebagai Draft'));
      await t.pumpAndSettle();

      expect(draftSaveCalls, 2);
      expect(savedDraft, isNotNull);
      expect(savedDraft!.scheduleName, 'Chest & Back');
      // Now page popped back to root Scaffold
      expect(find.text('Open Session'), findsOneWidget);
    },
  );

  testWidgets(
    'Leave guard Buang Sesi prompts second confirmation with schedule name before discard',
    (t) async {
      int discardCalls = 0;
      String? discardedId;

      final schedule = WorkoutSchedule(
        id: 'sched_2',
        name: 'Leg Day Heavy',
        weekdays: [2],
        exercises: const [
          ScheduleExercise(
            name: 'Squat',
            muscle: 'legs',
            equipment: 'barbell',
            sets: 4,
            reps: 8,
          ),
        ],
      );

      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => Navigator.push(
                  ctx,
                  MaterialPageRoute(
                    builder: (_) => ActiveWorkoutSessionPage(
                      schedule: schedule,
                      sessionId: 'session_target_discard',
                      onComplete: (_) async => true,
                      onDiscard: (id) async {
                        discardCalls++;
                        discardedId = id;
                      },
                    ),
                  ),
                ),
                child: const Text('Open Session'),
              ),
            ),
          ),
        ),
      );

      await t.tap(find.text('Open Session'));
      await t.pumpAndSettle();

      // Tap Back
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();

      // Tap "Buang Sesi"
      await t.tap(find.text('Buang Sesi'));
      await t.pumpAndSettle();

      // Second confirmation dialog must show schedule name
      expect(
        find.textContaining('Yakin ingin membuang sesi "Leg Day Heavy"'),
        findsOneWidget,
      );
      expect(find.text('Batal'), findsOneWidget);
      expect(find.text('Buang'), findsOneWidget);

      // Cancel does not discard and stays on page
      await t.tap(find.text('Batal'));
      await t.pumpAndSettle();
      expect(discardCalls, 0);
      expect(find.text('Leg Day Heavy'), findsOneWidget);

      // Tap Back, tap "Buang Sesi", now confirm "Buang"
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      await t.tap(find.text('Buang Sesi'));
      await t.pumpAndSettle();
      await t.tap(find.text('Buang'));
      await t.pumpAndSettle();

      expect(discardCalls, 1);
      expect(discardedId, 'session_target_discard');
      expect(find.text('Open Session'), findsOneWidget);
    },
  );
}
