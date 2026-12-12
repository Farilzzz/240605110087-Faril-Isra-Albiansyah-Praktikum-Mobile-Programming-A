import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:aplikasi_gym/controller/exercise_controller.dart';
import 'package:aplikasi_gym/model/exercise_model.dart';
import 'package:aplikasi_gym/service/api_service.dart';
import 'package:aplikasi_gym/view/workout/detail_exercise_page.dart';
import 'package:aplikasi_gym/view/workout/list_all_exercise_page.dart';

class _FakeSuccessApi extends ApiService {
  _FakeSuccessApi() : super(apiKey: 'dummy');
  @override
  Future<List<ExerciseModel>> fetchExercises(String muscle) async {
    return [
      ExerciseModel(
        name: muscle == 'lats' ? 'Lat Pulldown' : 'Overhead Press',
        muscle: muscle,
        equipment: 'barbell',
        difficulty: 'intermediate',
        instructions: 'Press the barbell overhead with full lockout.',
        type: 'strength',
        safetyInfo: 'Keep core tight and do not arch lower back excessively.',
      ),
    ];
  }
}

class _FakeErrorApi extends ApiService {
  _FakeErrorApi() : super(apiKey: 'dummy');
  @override
  Future<List<ExerciseModel>> fetchExercises(String muscle) async {
    throw const ExerciseApiException('Gagal memuat latihan: server down');
  }
}

void main() {
  testWidgets('selector loads lats and resets the visible search', (
    tester,
  ) async {
    Get.reset();
    final c = Get.put(ExerciseController(apiService: _FakeSuccessApi()));
    await c.fetchExercises('shoulders');
    await tester.pumpWidget(
      GetMaterialApp(home: ListAllExercisePage(categoryName: 'shoulders')),
    );
    await tester.enterText(find.byType(TextField), 'absent');
    await tester.pumpAndSettle();
    expect(c.filteredList, isEmpty);
    await tester.tap(find.byKey(const Key('muscle-selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lats').last);
    await tester.pumpAndSettle();
    expect(c.selectedMuscle, 'lats');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    expect(c.filteredList.length, 1);
  });

  testWidgets('long equipment badges fit a narrow Android viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Get.reset();
    Get.put(ExerciseController(apiService: _FakeSuccessApi()));
    final exercise = ExerciseModel.fromJson({
      'name': 'Press',
      'muscle': 'shoulders',
      'equipments': [
        'adjustable dumbbells',
        'incline exercise bench',
        'resistance bands with handles',
      ],
      'difficulty': 'intermediate',
    });
    await tester.pumpWidget(
      GetMaterialApp(home: DetailExercisePage(exercise: exercise)),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(exercise.equipment.toUpperCase()), findsOneWidget);
  });

  testWidgets('detail shows source fields and keeps quick log action', (
    tester,
  ) async {
    Get.reset();
    Get.put(ExerciseController(apiService: _FakeSuccessApi()));
    final exercise = (await _FakeSuccessApi().fetchExercises(
      'shoulders',
    )).single;
    await tester.pumpWidget(
      GetMaterialApp(home: DetailExercisePage(exercise: exercise)),
    );
    await tester.pumpAndSettle();
    expect(find.text('strength'), findsOneWidget);
    expect(find.text(exercise.safetyInfo), findsOneWidget);
    expect(find.text(exercise.instructions), findsOneWidget);
    expect(find.text('Add to Workout'), findsOneWidget);
    await tester.tap(find.text('Add to Workout'));
    await tester.pumpAndSettle();
    expect(find.text('Tambahkan ke Jadwal'), findsOneWidget);
    expect(find.text('Catat Latihan Sekarang'), findsOneWidget);
  });
  setUp(() {
    Get.reset();
  });

  testWidgets(
    'ListAllExercisePage displays error state and retry button on failure',
    (tester) async {
      final controller = ExerciseController(apiService: _FakeErrorApi());
      Get.put(controller);
      await controller.fetchExercises('shoulders');

      await tester.pumpWidget(
        GetMaterialApp(home: ListAllExercisePage(categoryName: 'shoulders')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat latihan: server down'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Coba Lagi'), findsOneWidget);
    },
  );
}
