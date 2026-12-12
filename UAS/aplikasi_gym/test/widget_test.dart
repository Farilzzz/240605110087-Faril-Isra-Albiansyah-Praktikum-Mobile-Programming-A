import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_gym/widgets/custom_button.dart';

void main() {
  testWidgets('Loading button prevents duplicate submit', (tester) async {
    var clicks = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomButton(
            text: 'Save',
            onPressed: () => clicks++,
            isLoading: true,
            color: Colors.cyan,
            textColor: Colors.black,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(ElevatedButton));
    expect(clicks, 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
