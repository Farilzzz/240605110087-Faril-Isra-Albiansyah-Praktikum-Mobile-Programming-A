import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:aplikasi_gym/controller/exercise_controller.dart';
import 'package:aplikasi_gym/view/workout/detail_exercise_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/model/exercise_model.dart';

void main() {
  testWidgets(
    'detail pages through optional images with contain and local error fallback',
    (t) async {
      Get.reset();
      addTearDown(Get.reset);
      Get.put(ExerciseController());
      await t.pumpWidget(
        GetMaterialApp(
          home: DetailExercisePage(
            exercise: const ExerciseModel(
              name: 'Row',
              muscle: 'back',
              equipment: '',
              difficulty: '',
              instructions: '',
              images: [
                'https://fixture.invalid/one.png',
                'https://fixture.invalid/two.png',
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final pager = t.widget<PageView>(find.byType(PageView));
      expect(pager.childrenDelegate.estimatedChildCount, 2);
      await t.drag(find.byType(PageView), const Offset(-650, 0));
      await t.pumpAndSettle();
      final scrollable = t.state<ScrollableState>(
        find.descendant(
          of: find.byType(PageView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(scrollable.position.pixels, greaterThan(0));
      for (final image in t.widgetList<Image>(find.byType(Image))) {
        expect(image.fit, BoxFit.contain);
      }
      expect(
        find.byWidgetPredicate((w) => w is Image && w.image is AssetImage),
        findsWidgets,
      );
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('absent media uses bundled contain illustration', (t) async {
    Get.reset();
    addTearDown(Get.reset);
    Get.put(ExerciseController());
    await t.pumpWidget(
      GetMaterialApp(
        home: DetailExercisePage(
          exercise: const ExerciseModel(
            name: 'Row',
            muscle: 'back',
            equipment: '',
            difficulty: '',
            instructions: '',
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(PageView), findsNothing);
    expect(t.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
    expect(t.takeException(), isNull);
  });
  test('images accepts only usable HTTP URLs from optional lists', () {
    final dynamic model = ExerciseModel.fromJson({
      'images': [
        ' https://example.com/a.jpg ',
        'http://example.com/b.png',
        '',
        null,
        42,
        'bad',
        'file:///a',
      ],
    });
    expect(model.images, [
      'https://example.com/a.jpg',
      'http://example.com/b.png',
    ]);
  });
  for (final value in [null, [], '', 42]) {
    test('missing or malformed images $value stays empty', () {
      final dynamic model = ExerciseModel.fromJson({'images': value});
      expect(model.images, isEmpty);
    });
  }
  test('absent images stays empty', () {
    final dynamic model = ExerciseModel.fromJson({});
    expect(model.images, isEmpty);
  });
}
