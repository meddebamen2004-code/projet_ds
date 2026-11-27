import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the id of the remembered user in the phone's encrypted storage
/// (Android Keystore). The password is never stored.
class SessionService {
  static const _key = 'session_user_id';
  final FlutterSecureStorage _storage;

  SessionService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  Future<void> saveUserId(int id) =>
      _storage.write(key: _key, value: id.toString());

  Future<int?> readUserId() async {
    final value = await _storage.read(key: _key);
    return value == null ? null : int.tryParse(value);
  }

  Future<void> clear() => _storage.delete(key: _key);
}