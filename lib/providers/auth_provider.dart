import 'package:flutter/material.dart';

import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/session_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _service;
  final SessionService _session;

  AuthProvider({AuthService? service, SessionService? session})
      : _service = service ?? AuthService(),
        _session = session ?? SessionService();

  User? _user;
  bool _loading = false;
  bool _ready = false; // true once the saved session has been checked
  String? _error;

  User? get user => _user;
  bool get isLoading => _loading;
  bool get isReady => _ready;
  String? get error => _error;

  /// Called once at startup: reopens the session of a remembered user.
  Future<void> restoreSession() async {
    try {
      final id = await _session.readUserId();
      if (id != null) {
        _user = await _service.getUserById(id);
        if (_user == null) await _session.clear(); // account no longer exists
      }
    } catch (_) {
      _user = null;
    }
    _ready = true;
    notifyListeners();
  }

  /// Runs an action with loading/error handling. Returns true on success.
  Future<bool> _run(Future<void> Function() action) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } catch (_) {
      _error = 'Une erreur est survenue. Réessayez.';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> signIn(String email, String password,
          {bool remember = false}) =>
      _run(() async {
        _user = await _service.signIn(email, password);
        if (remember) {
          await _session.saveUserId(_user!.id!);
        } else {
          await _session.clear();
        }
      });

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) =>
      _run(() async {
        _user = await _service.register(
            name: name, email: email, password: password, role: role);
        await _session.clear(); // a new account is not remembered by default
      });

  /// Returns the demo code, or null on error (see [error]).
  Future<String?> requestResetCode(String email) async {
    String? code;
    final ok =
        await _run(() async => code = await _service.requestResetCode(email));
    return ok ? code : null;
  }

  Future<bool> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _run(() => _service.resetPassword(
          email: email, code: code, newPassword: newPassword));

  Future<void> signOut() async {
    _user = null;
    notifyListeners();
    await _session.clear();
  }
}