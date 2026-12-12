import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:aplikasi_gym/controller/exercise_controller.dart';
import 'package:aplikasi_gym/controller/workout_log_controller.dart';
import 'package:aplikasi_gym/model/exercise_model.dart';
import 'package:aplikasi_gym/service/workout_log_repository.dart';
import 'package:aplikasi_gym/view/workout/detail_exercise_page.dart';

void main() {
  testWidgets(
    'chooser to quick log keeps controller alive and saves above keyboard',
    (t) async {
      Get.reset();
      t.view.physicalSize = const Size(360, 740);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      addTearDown(Get.reset);
      final repo = InMemoryWorkoutLogRepository();
      final c = Get.put(WorkoutLogController(repository: repo));
      Get.put(ExerciseController());
      await t.pumpWidget(
        GetMaterialApp(
          home: DetailExercisePage(
            exercise: const ExerciseModel(
              name: 'Row',
              muscle: 'back',
              equipment: 'cable',
              difficulty: '',
              instructions: 'Pull',
            ),
          ),
        ),
      );
      await t.tap(find.text('Add to Workout'));
      await t.pumpAndSettle();
      await t.tap(find.text('Catat Latihan Sekarang'));
      await t.pumpAndSettle();
      expect(Get.find<WorkoutLogController>(), same(c));
      expect(c.isClosed, isFalse);
      await t.enterText(find.byType(TextField).at(0), '20');
      await t.enterText(find.byType(TextField).at(1), '10');
      await t.enterText(find.byType(TextField).at(2), '3');
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Save Log'));
      expect(t.getBottomLeft(find.text('Save Log')).dy, lessThan(440));
      await t.tap(find.text('Save Log'));
      await t.pumpAndSettle();
      final logs = await repo.watchLogs().first;
      expect(logs, hasLength(1));
      expect(logs.single['exercise_name'], 'Row');
      expect(c.isClosed, isFalse);
      await t.pump(const Duration(seconds: 4));
      await t.pumpAndSettle();
    },
  );
}
