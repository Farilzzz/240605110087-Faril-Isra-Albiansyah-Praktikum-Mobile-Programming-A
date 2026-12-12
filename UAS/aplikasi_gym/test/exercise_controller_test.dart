import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/controller/exercise_controller.dart';
import 'package:aplikasi_gym/model/exercise_model.dart';
import 'package:aplikasi_gym/service/api_service.dart';

class _PendingApi extends ApiService {
  final response = Completer<List<ExerciseModel>>();
  bool closed = false;
  @override
  Future<List<ExerciseModel>> fetchExercises(String muscle) => response.future;
  @override
  void close() {
    closed = true;
    super.close();
  }
}

class _MockApi extends ApiService {
  String? lastMuscleQueried;
  bool shouldThrow = false;

  _MockApi() : super(apiKey: 'dummy');

  @override
  Future<List<ExerciseModel>> fetchExercises(String muscle) async {
    lastMuscleQueried = muscle;
    if (shouldThrow) {
      throw const ExerciseApiException('Gagal terhubung');
    }
    return [
      ExerciseModel(
        name: 'Incline Dumbbell Press',
        muscle: muscle,
        equipment: 'dumbbell',
        difficulty: 'intermediate',
        instructions: 'Press upwards',
      ),
      ExerciseModel(
        name: 'Cable Fly',
        muscle: muscle,
        equipment: 'cable',
        difficulty: 'beginner',
        instructions: 'Bring cables together',
      ),
    ];
  }
}

void main() {
  late _MockApi mockApi;
  late ExerciseController controller;

  setUp(() {
    mockApi = _MockApi();
    controller = ExerciseController(apiService: mockApi);
  });

  group('ExerciseController', () {
    test('new category clears stale name and muscle filters', () async {
      await controller.fetchExercises('chest');
      controller.runFilter('absent');
      controller.setMuscleFilter('chest');
      await controller.fetchExercises('lats');
      expect(controller.filteredList.length, 2);
    });

    test('search survives reload and trims case', () async {
      await controller.fetchExercises('chest');
      controller.runFilter('  CABLE  ');
      await controller.fetchExercises('chest');
      expect(controller.filteredList.map((e) => e.name), ['Cable Fly']);
    });
    test(
      'muscle selector loads exact target and clears visible search',
      () async {
        await controller.fetchExercises('chest');
        controller.runFilter('absent');
        await controller.setMuscleFilter('lats');
        expect(mockApi.lastMuscleQueried, 'lats');
        expect(controller.filteredList.length, 2);
        expect(controller.query, isEmpty);
        expect(controller.selectedMuscle, 'lats');
      },
    );
    test('disposing closes API and ignores pending responses', () async {
      final api = _PendingApi();
      final c = ExerciseController(apiService: api);
      final pending = c.fetchExercises('chest');
      c.onClose();
      api.response.complete([
        const ExerciseModel(
          name: 'late',
          muscle: 'chest',
          equipment: '',
          difficulty: '',
          instructions: '',
        ),
      ]);
      await pending;
      expect(api.closed, isTrue);
      expect(c.exerciseList, isEmpty);
      expect(c.isLoading.value, isFalse);
    });
    test('maps shoulders directly to shoulders endpoint', () async {
      await controller.fetchExercises('shoulders');
      expect(mockApi.lastMuscleQueried, 'shoulders');
      expect(controller.exerciseList.length, 2);
      expect(controller.filteredList.length, 2);
      expect(controller.errorMessage.value, isEmpty);
    });

    test('maps back category to middle_back endpoint', () async {
      await controller.fetchExercises('back');
      expect(mockApi.lastMuscleQueried, 'middle_back');
    });

    test('maps legs category to quadriceps endpoint', () async {
      await controller.fetchExercises('legs');
      expect(mockApi.lastMuscleQueried, 'quadriceps');
    });

    test(
      'filters list locally without changing original exerciseList',
      () async {
        await controller.fetchExercises('chest');
        expect(controller.exerciseList.length, 2);

        controller.runFilter('incline');
        expect(controller.filteredList.length, 1);
        expect(controller.filteredList.first.name, 'Incline Dumbbell Press');
        expect(controller.exerciseList.length, 2);

        controller.runFilter('');
        expect(controller.filteredList.length, 2);
      },
    );

    test('captures error message and clears lists on failure', () async {
      mockApi.shouldThrow = true;
      await controller.fetchExercises('biceps');
      expect(controller.errorMessage.value, 'Gagal terhubung');
      expect(controller.exerciseList, isEmpty);
      expect(controller.filteredList, isEmpty);
    });

    test('getImageAsset maps correctly for category names', () {
      expect(controller.getImageAsset('chest'), 'assets/images/chest.png');
      expect(controller.getImageAsset('back'), 'assets/images/back.png');
      expect(
        controller.getImageAsset('shoulders'),
        'assets/images/shoulders.png',
      );
      expect(controller.getImageAsset('legs'), 'assets/images/legs.jpg');
      expect(controller.getImageAsset('unknown'), 'assets/images/gym_logo.png');
    });
  });
}
