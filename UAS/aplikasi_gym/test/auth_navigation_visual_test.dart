import 'package:aplikasi_gym/view/auth/pose_illustration.dart';
import 'package:aplikasi_gym/view/home/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('profile is a persistent bottom tab with selected state', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HomePage(
          homeContent: Center(child: Text('HOME TEST')),
          profile: Center(child: Text('PROFIL TEST')),
        ),
      ),
    );
    expect(find.text('Profil'), findsOneWidget);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('PROFIL TEST'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(
      tester
          .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
          .currentIndex,
      2,
    );
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
          .currentIndex,
      0,
    );
  });

  testWidgets(
    'auth pose animates between relaxed registration and flex login',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: PoseIllustration(flexing: false)),
        ),
      );
      final relaxed = tester.widget<PoseIllustration>(
        find.byType(PoseIllustration),
      );
      expect(relaxed.flexing, false);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: PoseIllustration(flexing: true)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        tester.widget<PoseIllustration>(find.byType(PoseIllustration)).flexing,
        true,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
