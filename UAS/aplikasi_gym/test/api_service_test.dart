import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:aplikasi_gym/service/api_service.dart';

void main() {
  group('ApiService (ExerciseDB OSS)', () {
    test(
      'ExerciseDB OSS request parses live schema with gifUrl, equipments, and instructions',
      () async {
        final api = ApiService(
          client: MockClient((request) async {
            expect(request.url.host, 'oss.exercisedb.dev');
            expect(request.url.path, '/api/v1/exercises');
            expect(request.url.queryParameters['bodyParts'], 'shoulders');
            return http.Response(
              '''{"success":true,"meta":{"total":1,"hasNextPage":false,"hasPreviousPage":false,"nextCursor":null},"data":[{"exerciseId":"01qpYSe","name":"shoulder press","gifUrl":"https://static.exercisedb.dev/media/01qpYSe.gif","bodyParts":["shoulders"],"equipments":["dumbbell"],"targetMuscles":["shoulders"],"secondaryMuscles":["triceps"],"instructions":["Hold the dumbbells","Press upward"]}]}''',
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        );
        final data = await api.fetchExercises('shoulders');
        expect(data.single.name, 'shoulder press');
        expect(data.single.equipment, 'dumbbell');
        expect(
          data.single.gifUrl,
          'https://static.exercisedb.dev/media/01qpYSe.gif',
        );
        expect(data.single.instructions, 'Hold the dumbbells\nPress upward');
        api.close();
      },
    );

    test('throws ExerciseApiException on HTTP non-200 status', () async {
      final api = ApiService(
        client: MockClient((_) async => http.Response('Forbidden', 403)),
      );
      expect(
        () => api.fetchExercises('biceps'),
        throwsA(
          predicate(
            (e) => e is ExerciseApiException && e.message.contains('403'),
          ),
        ),
      );
      api.close();
    });

    test('throws ExerciseApiException on network client exception', () async {
      final api = ApiService(
        client: MockClient((_) async => throw http.ClientException('Offline')),
      );
      expect(
        () => api.fetchExercises('triceps'),
        throwsA(
          predicate(
            (e) => e is ExerciseApiException && e.message.contains('terhubung'),
          ),
        ),
      );
      api.close();
    });

    test('throws ExerciseApiException on timeout', () async {
      final api = ApiService(
        timeout: const Duration(milliseconds: 20),
        client: MockClient((_) async {
          await Future.delayed(const Duration(milliseconds: 50));
          return http.Response('[]', 200);
        }),
      );
      expect(
        () => api.fetchExercises('abdominals'),
        throwsA(
          predicate(
            (e) =>
                e is ExerciseApiException &&
                (e.message.contains('batas waktu') ||
                    e.message.contains('timeout')),
          ),
        ),
      );
      api.close();
    });

    test(
      'throws ExerciseApiException on invalid schema / non-list response',
      () async {
        final api = ApiService(
          client: MockClient(
            (_) async => http.Response('{"error":"not array"}', 200),
          ),
        );
        expect(
          () => api.fetchExercises('lats'),
          throwsA(predicate((e) => e is ExerciseApiException)),
        );
        api.close();
      },
    );
  });
}
