import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_crud_api/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Model Post Test', () {
    test('Post model instansiasi langsung', () {
      final now = DateTime.now();
      final post = Post(
        id: 1,
        userId: 2,
        title: 'Belajar Flutter',
        body: 'CRUD REST API',
        createdAt: now,
      );
      expect(post.id, 1);
      expect(post.userId, 2);
      expect(post.title, 'Belajar Flutter');
      expect(post.body, 'CRUD REST API');
      expect(post.createdAt, now);
    });

    test('Post.fromJson parsing lengkap', () {
      final json = {
        'id': 10,
        'userId': 5,
        'title': 'Test Title',
        'body': 'Test Body',
      };
      final post = Post.fromJson(json);
      expect(post.id, 10);
      expect(post.userId, 5);
      expect(post.title, 'Test Title');
      expect(post.body, 'Test Body');
      expect(post.createdAt, isNotNull);
    });
  });

  group('Widget & CRUD Interaksi', () {
    testWidgets('Tampilan awal saat createdPost null', (tester) async {
      await tester.pumpWidget(const MyApp());
      expect(find.text('Demo CRUD client-server'), findsOneWidget);
      expect(find.text('Demo CRUD client-server di Flutter'), findsOneWidget);
      expect(find.byType(Card), findsNothing);
      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWidgets('GET gagal (HTTP 404) memicu SnackBar merah', (tester) async {
      final client = MockClient((request) async {
        return http.Response('Not Found', 404);
      });
      await tester.pumpWidget(MaterialApp(home: HomePage(client: client)));
      await tester.tap(find.byTooltip('Ambil Post Contoh (GET)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Gagal memuat post (GET)'), findsOneWidget);
    });

    testWidgets('GET exception jaringan memicu SnackBar Error', (tester) async {
      final client = MockClient((request) async {
        throw http.ClientException('Koneksi terputus');
      });
      await tester.pumpWidget(MaterialApp(home: HomePage(client: client)));
      await tester.tap(find.byTooltip('Ambil Post Contoh (GET)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Error:'), findsOneWidget);
    });

    testWidgets('PUT gagal (HTTP 500) menampilkan SnackBar merah',
        (tester) async {
      final client = MockClient((request) async {
        if (request.method == 'POST') {
          return http.Response(
              jsonEncode({'id': 1, 'userId': 1, 'title': 'T', 'body': 'B'}),
              201);
        }
        return http.Response('Error', 500);
      });
      await tester.pumpWidget(MaterialApp(home: HomePage(client: client)));
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'T');
      await tester.enterText(find.byType(TextField).at(1), 'B');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Update').last);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'T2');
      await tester.enterText(find.byType(TextField).at(1), 'B2');
      await tester.tap(find.text('Update').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Gagal mengupdate post'), findsOneWidget);
    });

    testWidgets(
        'DELETE gagal (HTTP 500) menampilkan SnackBar merah dan Card tetap ada',
        (tester) async {
      final client = MockClient((request) async {
        if (request.method == 'POST') {
          return http.Response(
              jsonEncode({'id': 1, 'userId': 1, 'title': 'T', 'body': 'B'}),
              201);
        }
        return http.Response('Error', 500);
      });
      await tester.pumpWidget(MaterialApp(home: HomePage(client: client)));
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'T');
      await tester.enterText(find.byType(TextField).at(1), 'B');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hapus'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Gagal menghapus post'), findsOneWidget);
      expect(find.byType(Card), findsOneWidget);
    });

    testWidgets(
        'Responsivitas Compact Viewport 320x568 tanpa overflow saat keyboard aktif',
        (tester) async {
      tester.view.physicalSize = const Size(320 * 2, 568 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MyApp());
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      // Simulasikan keyboard muncul dengan viewInsets
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 2);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Tambah Post'), findsOneWidget);
    });
  });
}
