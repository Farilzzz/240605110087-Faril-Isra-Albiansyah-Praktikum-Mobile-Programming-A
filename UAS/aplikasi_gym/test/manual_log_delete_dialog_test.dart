import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:aplikasi_gym/controller/workout_log_controller.dart';
import 'package:aplikasi_gym/service/workout_log_repository.dart';
import 'package:aplikasi_gym/view/workout/workout_log_page.dart';

void main() {
  tearDown(() {
    Get.reset();
  });

  testWidgets(
    'Manual log delete requires confirmation with exercise name: cancel retains, confirm deletes',
    (t) async {
      final repo = InMemoryWorkoutLogRepository();
      await repo.addSingleLog({
        'exercise_name': 'Barbell Curl',
        'sets': 3,
        'reps': 10,
        'weight': 30.0,
      });

      final c = WorkoutLogController(repository: repo);
      Get.put<WorkoutLogController>(c);

      await t.pumpWidget(const GetMaterialApp(home: WorkoutLogPage()));
      await t.pumpAndSettle();

      expect(find.text('Barbell Curl'), findsOneWidget);

      // Tap delete icon
      await t.tap(find.byTooltip('Delete log'));
      await t.pumpAndSettle();

      // Dialog appears with exercise name
      expect(find.text('Hapus Latihan?'), findsOneWidget);
      expect(find.textContaining('Barbell Curl'), findsWidgets);
      expect(find.text('Batal'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);

      // Cancel does not delete
      await t.tap(find.text('Batal'));
      await t.pumpAndSettle();
      expect(c.logList.length, 1);

      // Tap delete again and confirm
      await t.tap(find.byTooltip('Delete log'));
      await t.pumpAndSettle();
      await t.tap(find.text('Hapus'));
      await t.pumpAndSettle();

      expect(c.logList.length, 0);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
    },
  );
}
