import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:pointycastle/export.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'local_database.dart';

class LocalUser {
  final String id, email, name;
  final double? weightKg, heightCm;
  final String? goal, experience;
  final int? frequency;
  const LocalUser(
    this.id,
    this.email,
    this.name,
    this.weightKg,
    this.heightCm,
    this.goal,
    this.experience,
    this.frequency,
  );
  bool get onboarded =>
      name.trim().isNotEmpty &&
      weightKg != null &&
      heightCm != null &&
      goal != null;
  factory LocalUser.fromRow(Map<String, Object?> r) => LocalUser(
    r['id'] as String,
    r['email'] as String,
    r['name'] as String,
    (r['weight_kg'] as num?)?.toDouble(),
    (r['height_cm'] as num?)?.toDouble(),
    r['goal'] as String?,
    r['experience'] as String?,
    r['frequency'] as int?,
  );
}

class LocalAuth {
  LocalAuth({Future<Database> Function()? dbProvider})
    : _dbProvider = dbProvider;
  final Future<Database> Function()? _dbProvider;
  Future<Database> get _db async =>
      _dbProvider == null ? LocalDatabase.instance.database : _dbProvider();
  static const _sessionKey = 'getfit_local_user_id';
  static Uint8List _derive(String password, Uint8List salt) {
    final pbkdf = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(Pbkdf2Parameters(salt, 120000, 32));
    return pbkdf.process(Uint8List.fromList(utf8.encode(password)));
  }

  static Uint8List _deriveInBackground((String, Uint8List) input) =>
      _derive(input.$1, input.$2);

  static bool _equal(Uint8List a, Uint8List b) {
    var diff = a.length ^ b.length;
    for (var i = 0; i < a.length && i < b.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  Future<LocalUser> register(String email, String password) async {
    final normalized = email.trim().toLowerCase();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(normalized)) {
      throw ArgumentError('Alamat email tidak valid');
    }
    if (password.length < 10) {
      throw ArgumentError('Kata sandi minimal 10 karakter');
    }
    final db = await _db;
    if ((await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [normalized],
    )).isNotEmpty) {
      throw StateError('Email sudah terdaftar');
    }
    final salt = Uint8List.fromList(
      List.generate(24, (_) => Random.secure().nextInt(256)),
    );
    final id =
        'user_${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(1 << 32)}';
    final hash = await compute(_deriveInBackground, (password, salt));
    try {
      await db.insert('users', {
        'id': id,
        'email': normalized,
        'password_hash': base64Encode(hash),
        'salt': base64Encode(salt),
        'name': '',
      });
    } on DatabaseException {
      throw StateError('Email sudah terdaftar');
    }
    return (await getUser(id))!;
  }

  Future<LocalUser?> login(String email, String password) async {
    final db = await _db;
    final rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final hash = await compute(_deriveInBackground, (
      password,
      base64Decode(row['salt'] as String),
    ));
    if (!_equal(hash, base64Decode(row['password_hash'] as String))) {
      return null;
    }
    return LocalUser.fromRow(row);
  }

  Future<LocalUser?> getUser(String id) async {
    final rows = await (await _db).query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : LocalUser.fromRow(rows.first);
  }

  Future<void> completeProfile(
    String id, {
    required String name,
    required double weightKg,
    required double heightCm,
    required String goal,
    String? experience,
    int? frequency,
  }) async {
    if (name.trim().isEmpty ||
        !weightKg.isFinite ||
        weightKg < 20 ||
        weightKg > 500 ||
        !heightCm.isFinite ||
        heightCm < 80 ||
        heightCm > 250 ||
        !const ['Strength', 'Muscle', 'Weight loss', 'Health'].contains(goal) ||
        (frequency != null && (frequency < 1 || frequency > 7))) {
      throw ArgumentError('Data profil tidak valid');
    }
    final count = await (await _db).update(
      'users',
      {
        'name': name.trim(),
        'weight_kg': weightKg,
        'height_cm': heightCm,
        'goal': goal,
        'experience': experience,
        'frequency': frequency,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    if (count != 1) throw StateError('Akun tidak ditemukan');
  }

  Future<void> setSession(String id) async {
    if (await getUser(id) == null) throw StateError('Akun tidak ditemukan');
    await (await SharedPreferences.getInstance()).setString(_sessionKey, id);
  }

  Future<LocalUser?> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_sessionKey);
    if (id == null) return null;
    final user = await getUser(id);
    if (user == null) await prefs.remove(_sessionKey);
    return user;
  }

  Future<void> logout() async =>
      (await SharedPreferences.getInstance()).remove(_sessionKey);
}
