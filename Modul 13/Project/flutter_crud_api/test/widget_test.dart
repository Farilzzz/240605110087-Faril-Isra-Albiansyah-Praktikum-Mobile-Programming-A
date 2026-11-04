import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_fonts/google_fonts.dart' show GoogleFonts;
import 'package:flutter_crud_api/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('Post.fromJson memetakan field dan fallback userId', () {
    final post = Post.fromJson({'id': 9, 'title': 'A', 'body': 'B'});
    expect(post.id, 9);
    expect(post.userId, 1);
    expect(post.title, 'A');
    expect(post.body, 'B');
    expect(post.createdAt, isA<DateTime>());
  });

  testWidgets('GET mengambil post dan menampilkan Card', (tester) async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/posts/1');
      return http.Response(
          jsonEncode(
              {'id': 1, 'userId': 2, 'title': 'Judul API', 'body': 'Isi API'}),
          200);
    });
    await tester.pumpWidget(MaterialApp(home: HomePage(client: client)));
    await tester.tap(find.byTooltip('Ambil Post Contoh (GET)'));
    await tester.pumpAndSettle();
    expect(find.text('Judul API'), findsOneWidget);
    expect(find.text('Isi API'), findsOneWidget);
    expect(find.byType(Card), findsOneWidget);
  });

  testWidgets('validasi dialog kosong tidak mengirim POST', (tester) async {
    var sent = 0;
    final client = MockClient((request) async {
      sent++;
      return http.Response('', 500);
    });
    await tester.pumpWidget(MaterialApp(home: HomePage(client: client)));
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(find.text('Tambah Post'), findsOneWidget);
    expect(find.text('Nama dan Pekerjaan harus diisi'), findsOneWidget);
    expect(sent, 0);
  });

  testWidgets('POST, PUT, DELETE memperbarui state dan URL', (tester) async {
    final methods = <String>[];
    final client = MockClient((request) async {
      methods.add('${request.method} ${request.url.path}');
      if (request.method == 'POST') {
        expect(jsonDecode(request.body)['title'], 'Nama Baru');
        return http.Response(
            jsonEncode({
              'id': 101,
              'userId': 1,
              'title': 'Nama Baru',
              'body': 'Pekerjaan Baru'
            }),
            201);
      }
      if (request.method == 'PUT') {
        expect(jsonDecode(request.body)['id'], 1);
        return http.Response(
            jsonEncode({
              'id': 1,
              'userId': 1,
              'title': 'Nama Edit',
              'body': 'Pekerjaan Edit'
            }),
            200);
      }
      return http.Response('{}', 200);
    });
    await tester.pumpWidget(MaterialApp(home: HomePage(client: client)));
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Nama Baru');
    await tester.enterText(find.byType(TextField).at(1), 'Pekerjaan Baru');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Nama Baru'), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update').last);
    await tester.pumpAndSettle();
    expect(find.text('Update Post'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'Nama Edit');
    await tester.enterText(find.byType(TextField).at(1), 'Pekerjaan Edit');
    await tester.tap(find.text('Update').last);
    await tester.pumpAndSettle();
    expect(find.text('Nama Edit'), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi Hapus'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Demo CRUD client-server di Flutter'), findsOneWidget);
    expect(methods, ['POST /posts', 'PUT /posts/1', 'DELETE /posts/1']);
  });

  testWidgets('POST gagal mempertahankan state awal dan SnackBar merah',
      (tester) async {
    final client = MockClient((request) async => http.Response('bad', 500));
    await tester.pumpWidget(MaterialApp(home: HomePage(client: client)));
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'A');
    await tester.enterText(find.byType(TextField).at(1), 'B');
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Gagal menambahkan post'), findsOneWidget);
    expect(find.byType(Card), findsNothing);
  });
}
