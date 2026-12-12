import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/service/local_auth.dart';
import 'package:aplikasi_gym/view/auth/auth_gate.dart';
import 'package:aplikasi_gym/view/auth/pose_illustration.dart';

class _FakeAuth extends LocalAuth {
  _FakeAuth();

  @override
  Future<LocalUser?> restore() async => null;

  @override
  Future<LocalUser> register(String email, String password) async =>
      const LocalUser(
        'user-1',
        'a@example.com',
        '',
        null,
        null,
        null,
        null,
        null,
      );

  @override
  Future<void> setSession(String id) async {}
}

void main() {
  testWidgets('new user sees login and registration then required onboarding', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: AuthGate(auth: _FakeAuth())));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Masuk'), findsWidgets);
    expect(find.text('Daftar'), findsOneWidget);
    expect(
      tester.widget<PoseIllustration>(find.byType(PoseIllustration)).flexing,
      true,
    );
    await tester.tap(find.text('Daftar'));
    await tester.pump(const Duration(milliseconds: 650));
    expect(
      tester.widget<PoseIllustration>(find.byType(PoseIllustration)).flexing,
      false,
    );
    expect(find.text('Buat akun'), findsNWidgets(2));
    await tester.enterText(find.byKey(const Key('email')), 'a@example.com');
    await tester.enterText(
      find.byKey(const Key('password')),
      'valid password 123',
    );
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Lengkapi profil'), findsOneWidget);
  });
}
