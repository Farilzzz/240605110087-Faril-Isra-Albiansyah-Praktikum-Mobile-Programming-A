/// Active local identity. No production repository may fall back to legacy owner=''.
class AccountContext {
  static String? _active;
  static String? get activeOwner => _active;
  static String get owner {
    final id = _active;
    if (id == null || id.isEmpty) throw StateError('Masuk terlebih dahulu');
    return id;
  }

  static void bind(String? id) {
    _active = id;
  }
}
