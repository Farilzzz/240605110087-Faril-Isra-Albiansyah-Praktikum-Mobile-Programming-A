import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokasi_flutter/main.dart';

void main() {
  testWidgets('initial screen shows location prompt and action', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Lokasi Saya'), findsOneWidget);
    expect(find.text('Tekan tombol untuk menampilkan lokasi.'), findsOneWidget);
    expect(find.text('TAMPILKAN LOKASI SAAT INI'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
    expect(find.byType(Card), findsOneWidget);
  });

  testWidgets('responsive layout on standard viewport without overflow', (tester) async {
    tester.view.physicalSize = const Size(360 * 2, 640 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const MyApp());
    expect(find.byType(Card), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
