import 'package:flutter/foundation.dart';

import '../app_state.dart';

/// A signed-in user.
@immutable
class Account {
  const Account({required this.name, required this.email});

  final String name;
  final String email;
}

/// A failed register or log in, with a message to show the user.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Local stand-in for an account backend. The backend has no accounts yet, so
/// accounts live in memory on this device and are gone when the app closes, like
/// the rest of the app's state. The async API matches what a real backend client
/// would offer, so the screens won't change when one is added. A real backend must
/// store passwords hashed on the server, never like this.
class AuthService extends ChangeNotifier {
  AuthService(this._profile);

  final ValueNotifier<StudentProfile> _profile;
  final _accounts = <String, _StoredAccount>{}; // by normalized email
  Account? _current;

  Account? get currentUser => _current;
  bool get isSignedIn => _current != null;

  static const minPasswordLength = 8;

  // Field checks, shared by the forms (inline errors) and the service itself.
  // Each returns an error message, or null when the value is fine.
  static String? checkName(String name) => name.trim().isEmpty ? 'Enter your name' : null;

  static String? checkEmail(String email) {
    final e = email.trim();
    if (e.isEmpty) return 'Enter your email';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) return 'Enter a valid email address';
    return null;
  }

  static String? checkPassword(String password, {bool isNew = false}) {
    if (password.isEmpty) return 'Enter your password';
    if (isNew && password.length < minPasswordLength) {
      return 'Use at least $minPasswordLength characters';
    }
    return null;
  }

  Future<Account> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final error = checkName(name) ?? checkEmail(email) ?? checkPassword(password, isNew: true);
    if (error != null) throw AuthException(error);
    final key = _key(email);
    if (_accounts.containsKey(key)) {
      throw const AuthException('An account with this email already exists. Log in instead.');
    }
    final account = Account(name: name.trim(), email: email.trim());
    _accounts[key] = _StoredAccount(account, password, StudentProfile(name: account.name));
    _signIn(key);
    return account;
  }

  Future<Account> logIn({required String email, required String password}) async {
    final error = checkEmail(email) ?? checkPassword(password);
    if (error != null) throw AuthException(error);
    final stored = _accounts[_key(email)];
    if (stored == null || stored.password != password) {
      throw const AuthException('Email or password is incorrect.');
    }
    _signIn(_key(email));
    return stored.account;
  }

  /// Keeps the account's profile for the next log in and clears it from the app.
  void logOut() {
    final current = _current;
    if (current == null) return;
    _accounts[_key(current.email)]!.profile = _profile.value;
    _current = null;
    _profile.value = const StudentProfile();
    notifyListeners();
  }

  /// Forgets every account (tests).
  @visibleForTesting
  void reset() {
    _accounts.clear();
    _current = null;
    notifyListeners();
  }

  void _signIn(String key) {
    final stored = _accounts[key]!;
    _current = stored.account;
    _profile.value = stored.profile;
    notifyListeners();
  }

  static String _key(String email) => email.trim().toLowerCase();
}

class _StoredAccount {
  _StoredAccount(this.account, this.password, this.profile);

  final Account account;
  final String password;
  StudentProfile profile;
}
