import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../model/exercise_model.dart';
import 'api_service.dart';
import 'local_database.dart';
import 'account_context.dart';

class CatalogStore extends ChangeNotifier {
  CatalogStore._();
  static final instance = CatalogStore._();
  final _api = ApiService();
  final Map<String, ExerciseModel> items = {};
  final Map<String, ExerciseModel> favorites = {};
  final Set<String> _cursors = {};
  Future<void>? _initializing;
  String? _cursor;
  bool complete = false, syncing = false;
  int total = 0;
  String error = '';

  String? _owner;
  int _accountGeneration = 0;
  Future<void>? _favoritesLoading;
  final Set<String> _favoriteWrites = {};

  void bindOwner(String? owner) {
    if (_owner == owner) return;
    _owner = owner;
    final generation = ++_accountGeneration;
    favorites.clear();
    _favoritesLoading = owner == null
        ? null
        : _loadFavorites(owner, generation);
    // Keep load failures handled even before a catalog view is mounted.
    _favoritesLoading?.ignore();
    notifyListeners();
  }

  Future<void> _loadFavorites(String owner, int generation) async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'account_favorites',
      where: 'owner = ?',
      whereArgs: [owner],
    );
    final loaded = <String, ExerciseModel>{};
    for (final row in rows) {
      final e = ExerciseModel.fromJson(jsonDecode(row['snapshot'] as String));
      loaded[e.exerciseId] = e;
    }
    if (generation != _accountGeneration) return;
    favorites
      ..clear()
      ..addAll(loaded);
    notifyListeners();
  }

  Future<void> initialize() async {
    bindOwner(AccountContext.activeOwner);
    await (_initializing ??= _load());
    await _favoritesLoading;
  }

  Future<void> _load() async {
    try {
      final db = await LocalDatabase.instance.database;
      for (final row in await db.query('exercise_catalog')) {
        final e = ExerciseModel.fromJson(jsonDecode(row['snapshot'] as String));
        items[e.exerciseId] = e;
      }
      final state = await db.query('catalog_state', where: 'id = 1');
      if (state.isNotEmpty) {
        _cursor = state.first['cursor'] as String?;
        complete = state.first['complete'] == 1;
        total = state.first['total'] as int;
        _cursors.addAll(
          (jsonDecode(state.first['cursors'] as String) as List).cast<String>(),
        );
      }
      notifyListeners();
    } catch (e) {
      error = 'Cache lokal gagal dimuat: $e';
      _initializing = null;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> sync() async {
    if (syncing) return;
    syncing = true;
    error = '';
    notifyListeners();
    try {
      await initialize();
      // Load one page per action, never download the whole catalog in a loop.
      if (!complete) {
        final p = await _api.fetchExercisesPage(limit: 25, cursor: _cursor);
        // Only the server's explicit terminal metadata marks a complete catalog.
        if (p.exercises.any((e) => e.exerciseId.isEmpty)) {
          throw const ExerciseApiException(
            'Respons berisi latihan tanpa ID. Sinkronisasi dihentikan.',
          );
        }
        final next = p.nextCursor;
        final stalled =
            p.hasNextPage &&
            (next == null ||
                next.isEmpty ||
                next == _cursor ||
                _cursors.contains(next) ||
                p.exercises.isEmpty);
        final db = await LocalDatabase.instance.database;
        final seen = {..._cursors, if (_cursor != null) _cursor!};
        await db.transaction((txn) async {
          for (final e in p.exercises) {
            await txn.insert('exercise_catalog', {
              'id': e.exerciseId,
              'snapshot': jsonEncode(e.toMap()),
            }, conflictAlgorithm: ConflictAlgorithm.replace);
          }
          await txn.insert('catalog_state', {
            'id': 1,
            'cursor': stalled ? _cursor : next,
            'complete': !p.hasNextPage ? 1 : 0,
            'total': p.total,
            'cursors': jsonEncode(seen.toList()),
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        });
        for (final e in p.exercises) {
          items[e.exerciseId] = e;
        }
        total = p.total;
        complete = !p.hasNextPage;
        if (!stalled) {
          _cursor = next;
          _cursors.addAll(seen);
        }
        notifyListeners();
        if (stalled) {
          throw const ExerciseApiException(
            'Cursor pagination berulang/tidak valid. Data parsial disimpan; coba Retry.',
          );
        }
      }
    } catch (e) {
      error =
          'Sinkronisasi terhenti. Data yang sudah dimuat tetap tersedia. $e';
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  /// A single fresh request for the visible filter, independent of background
  /// pagination/loading state. Keep existing cache and favorites on failure.
  Future<void> refreshVisible({
    required String bodyPart,
    required String name,
  }) async {
    final api = ApiService(timeout: const Duration(seconds: 10));
    try {
      final page = await api.fetchExercisesPage(
        limit: 25,
        bodyPart: bodyPart,
        name: name,
      );
      if (page.exercises.any((e) => e.exerciseId.isEmpty)) {
        throw const ExerciseApiException('Respons latihan tidak memiliki ID.');
      }
      final db = await LocalDatabase.instance.database;
      await db.transaction((txn) async {
        for (final e in page.exercises) {
          await txn.insert('exercise_catalog', {
            'id': e.exerciseId,
            'snapshot': jsonEncode(e.toMap()),
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });
      for (final e in page.exercises) {
        items[e.exerciseId] = e;
      }
      error = '';
      notifyListeners();
    } finally {
      api.close();
    }
  }

  Future<void> toggleFavorite(ExerciseModel e) async {
    if (e.exerciseId.isEmpty) {
      throw StateError('Latihan lama ini tidak memiliki ID API.');
    }
    final owner = AccountContext.owner;
    bindOwner(owner);
    final generation = _accountGeneration;
    final writeKey = '$generation:${e.exerciseId}';
    if (!_favoriteWrites.add(writeKey)) return;
    try {
      await initialize();
      if (generation != _accountGeneration) return;
      final db = await LocalDatabase.instance.database;
      if (generation != _accountGeneration) return;
      final removing = favorites.containsKey(e.exerciseId);
      if (removing) {
        await db.delete(
          'account_favorites',
          where: 'owner = ? AND id = ?',
          whereArgs: [owner, e.exerciseId],
        );
      } else {
        await db.insert('account_favorites', {
          'owner': owner,
          'id': e.exerciseId,
          'snapshot': jsonEncode(e.toMap()),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      if (generation != _accountGeneration) return;
      if (removing) {
        favorites.remove(e.exerciseId);
      } else {
        favorites[e.exerciseId] = e;
      }
      notifyListeners();
    } finally {
      _favoriteWrites.remove(writeKey);
    }
  }
}
