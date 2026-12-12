import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:sqflite/sqflite.dart';
import '../model/schedule.dart';
import 'local_database.dart';
import 'account_context.dart';

abstract class ScheduleRepository {
  String newId();
  Stream<List<WorkoutSchedule>> watch();
  Future<void> save(WorkoutSchedule schedule);
  Future<void> delete(String id);
}

class LocalScheduleRepository implements ScheduleRepository {
  final Future<Database> Function()? _dbProvider;
  final String owner;
  String get _where => "owner = ?";
  List<Object?> get _args => [owner];
  final Map<String, Set<StreamController<List<WorkoutSchedule>>>> _listeners =
      {};

  LocalScheduleRepository({
    Future<Database> Function()? dbProvider,
    String? owner,
  }) : _dbProvider = dbProvider,
       owner = owner ?? AccountContext.owner;

  Future<Database> _getDb() async {
    if (_dbProvider != null) return await _dbProvider();
    return await LocalDatabase.instance.database;
  }

  @override
  String newId() {
    final rand = Random().nextInt(9999).toString().padLeft(4, '0');
    return 'sched_${DateTime.now().millisecondsSinceEpoch}_$rand';
  }

  Future<List<WorkoutSchedule>> _loadList() async {
    final db = await _getDb();
    final rows = await db.query('schedules', where: _where, whereArgs: _args);

    final list = rows.map((row) {
      final exercisesJson = row['exercises'] as String? ?? '[]';
      final exercisesList = (jsonDecode(exercisesJson) as List? ?? [])
          .map(
            (e) =>
                ScheduleExercise.fromMap(Map<String, dynamic>.from(e as Map)),
          )
          .toList();

      final weekdaysJson = row['weekdays'] as String? ?? '[]';
      final weekdaysList = (jsonDecode(weekdaysJson) as List? ?? [])
          .map((d) => (d as num).toInt())
          .toList();

      return WorkoutSchedule(
        id: row['id'] as String,
        name: row['name'] as String,
        weekdays: weekdaysList,
        exercises: exercisesList,
        workoutMinutes: row['workout_minutes'] as int?,
        reminderMinutes: row['reminder_minutes'] as int? ?? 30,
        reminderEnabled:
            row['workout_minutes'] != null && row['reminder_enabled'] == 1,
      );
    }).toList();

    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  void _notify() async {
    final listeners = _listeners['all'];
    if (listeners == null || listeners.isEmpty) return;
    try {
      final items = await _loadList();
      for (final ctrl in Set.of(listeners)) {
        if (!ctrl.isClosed) {
          ctrl.add(items);
        }
      }
    } catch (e) {
      for (final ctrl in Set.of(listeners)) {
        if (!ctrl.isClosed) {
          ctrl.addError(e);
        }
      }
    }
  }

  @override
  Stream<List<WorkoutSchedule>> watch() {
    late StreamController<List<WorkoutSchedule>> ctrl;
    ctrl = StreamController<List<WorkoutSchedule>>.broadcast(
      onListen: () async {
        _listeners.putIfAbsent('all', () => {}).add(ctrl);
        try {
          final initial = await _loadList();
          if (!ctrl.isClosed) ctrl.add(initial);
        } catch (e) {
          if (!ctrl.isClosed) ctrl.addError(e);
        }
      },
      onCancel: () {
        _listeners['all']?.remove(ctrl);
      },
    );
    return ctrl.stream;
  }

  @override
  Future<void> save(WorkoutSchedule schedule) async {
    final db = await _getDb();
    final previous = await db.query(
      'schedules',
      where: 'id = ?',
      whereArgs: [schedule.id],
      limit: 1,
    );
    if (previous.isNotEmpty && previous.first['owner'] != owner) {
      throw StateError('Jadwal milik akun lain');
    }
    final row = {
      'id': schedule.id,
      'owner': owner,
      'name': schedule.name,
      'workout_minutes': schedule.workoutMinutes,
      'reminder_minutes': schedule.reminderMinutes,
      'reminder_enabled': schedule.reminderEnabled ? 1 : 0,
      'weekdays': jsonEncode(schedule.weekdays),
      'exercises': jsonEncode(
        schedule.exercises.map((e) => e.toMap()).toList(),
      ),
      'created_at': previous.isEmpty
          ? DateTime.now().toIso8601String()
          : previous.first['created_at'],
    };

    await db.insert(
      'schedules',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _notify();
  }

  @override
  Future<void> delete(String id) =>
      deleteWithDraftChoice(id, discardDrafts: false);

  Future<void> deleteWithDraftChoice(
    String id, {
    required bool discardDrafts,
  }) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.update(
        'schedule_occurrences',
        {'status': 'cancelled'},
        where:
            'schedule_id = ? AND due_at >= ? AND schedule_id IN (SELECT id FROM schedules WHERE owner = ?)',
        whereArgs: [id, DateTime.now().toIso8601String(), owner],
      );
      if (discardDrafts) {
        await txn.delete(
          'workout_logs',
          where:
              'schedule_id = ? AND owner = ? AND type = ? AND status IN (?, ?)',
          whereArgs: [id, owner, 'session', 'paused', 'in_progress'],
        );
      }
      await txn.delete(
        'schedules',
        where: 'id = ? AND owner = ?',
        whereArgs: [id, owner],
      );
    });
    _notify();
  }
}

class InMemoryScheduleRepository implements ScheduleRepository {
  final Map<String, Map<String, WorkoutSchedule>> _storage = {};
  final Map<String, Set<StreamController<List<WorkoutSchedule>>>> _listeners =
      {};
  int _idCounter = 0;

  List<WorkoutSchedule> _currentList() {
    final list = (_storage['all']?.values.toList() ?? [])
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return List.unmodifiable(list);
  }

  void _emit() {
    final current = _currentList();
    final active = _listeners['all'];
    if (active != null) {
      for (final ctrl in Set.of(active)) {
        if (!ctrl.isClosed) ctrl.add(current);
      }
    }
  }

  @override
  String newId() => 'sched_${++_idCounter}';

  @override
  Stream<List<WorkoutSchedule>> watch() {
    late StreamController<List<WorkoutSchedule>> ctrl;
    ctrl = StreamController<List<WorkoutSchedule>>.broadcast(
      onListen: () {
        _listeners.putIfAbsent('all', () => {}).add(ctrl);
        ctrl.add(_currentList());
      },
      onCancel: () {
        _listeners['all']?.remove(ctrl);
      },
    );
    return ctrl.stream;
  }

  @override
  Future<void> save(WorkoutSchedule schedule) async {
    final records = _storage.putIfAbsent('all', () => {});
    records[schedule.id] = schedule;
    _emit();
  }

  @override
  Future<void> delete(String id) async {
    _storage['all']?.remove(id);
    _emit();
  }
}
