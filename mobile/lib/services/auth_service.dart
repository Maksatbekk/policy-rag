import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../app_state.dart';
import '../models/ask_response.dart';
import 'api_client.dart';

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

/// Accounts on the backend (POST /auth/register, /auth/login, /auth/logout).
///
/// The server hashes passwords with bcrypt and returns a session token. The token is
/// kept in [ApiClient.token], so every request (including /ask) is sent as that user,
/// and the server saves each answered question to the account. Signing in loads that
/// saved history into the History tab; signing out clears it from the app.
///
/// The token lives in memory: closing the app signs the user out, and signing in
/// again brings the history back from the server.
class AuthService extends ChangeNotifier {
  AuthService(this._profile);

  final ValueNotifier<StudentProfile> _profile;
  // Program, degree and enrollment are not stored on the server; keep them per account
  // for this run of the app so logging back in restores them.
  final _profiles = <String, StudentProfile>{}; // by normalized email
  Account? _current;

  Account? get currentUser => _current;
  bool get isSignedIn => _current != null;

  static const minPasswordLength = 8;
  static const _timeout = Duration(seconds: 15);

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
    final res = await _send(() => http.post(_url('/auth/register'),
        headers: _headers,
        body: jsonEncode({'name': name.trim(), 'email': email.trim(), 'password': password})));
    if (res.statusCode == 409) {
      throw const AuthException('An account with this email already exists. Log in instead.');
    }
    return _signIn(res);
  }

  Future<Account> logIn({required String email, required String password}) async {
    final error = checkEmail(email) ?? checkPassword(password);
    if (error != null) throw AuthException(error);
    final res = await _send(() => http.post(_url('/auth/login'),
        headers: _headers, body: jsonEncode({'email': email.trim(), 'password': password})));
    if (res.statusCode == 401) throw const AuthException('Email or password is incorrect.');
    return _signIn(res);
  }

  /// Signs out on this device right away; tells the server in the background.
  void logOut() {
    final current = _current;
    if (current == null) return;
    final headers = _headers; // still carries the token
    _profiles[_key(current.email)] = _profile.value;
    _current = null;
    ApiClient.token = null;
    _profile.value = const StudentProfile();
    chatHistory.clear(); // the history belongs to the account; it comes back on log in
    notifyListeners();
    unawaited(http.post(_url('/auth/logout'), headers: headers).timeout(_timeout).then((_) {},
        onError: (_) {})); // if the server can't be reached, the session just expires
  }

  /// Deletes the signed-in user's saved history on the server (the History tab's Clear).
  Future<void> clearSavedHistory() async {
    if (!isSignedIn) return;
    try {
      await http.delete(_url('/history'), headers: _headers).timeout(_timeout);
    } catch (_) {
      // Cleared in the app; the server copy stays until the next try
    }
  }

  /// Forgets every account (tests).
  @visibleForTesting
  void reset() {
    _profiles.clear();
    _current = null;
    ApiClient.token = null;
    notifyListeners();
  }

  // ---------- internals ----------

  static Uri _url(String path) => Uri.parse('${ApiClient.defaultBaseUrl()}$path');

  static Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (ApiClient.token != null) 'Authorization': 'Bearer ${ApiClient.token}',
      };

  /// Runs a request, turning network failures into messages the form can show.
  static Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on TimeoutException {
      throw const AuthException('The server took too long to answer. Try again.');
    } on SocketException {
      throw const AuthException("Can't reach the server. Make sure the backend is running.");
    } on http.ClientException {
      throw const AuthException("Can't reach the server. Make sure the backend is running.");
    }
  }

  static dynamic _json(http.Response res) => jsonDecode(utf8.decode(res.bodyBytes));

  Future<Account> _signIn(http.Response res) async {
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw AuthException('Server error (${res.statusCode}). Try again.');
    }
    final body = _json(res) as Map<String, dynamic>;
    final user = body['user'] as Map<String, dynamic>;
    final email = user['email'] as String;
    final account = Account(name: (user['name'] as String?) ?? email.split('@').first, email: email);

    ApiClient.token = body['token'] as String;
    _current = account;
    _profile.value = _profiles[_key(email)] ?? StudentProfile(name: account.name);
    notifyListeners();
    await _loadHistory();
    return account;
  }

  /// Replaces the History tab with the account's saved questions (oldest first).
  Future<void> _loadHistory() async {
    try {
      final res = await http.get(_url('/history'), headers: _headers).timeout(_timeout);
      if (res.statusCode != 200) return;
      final items = (_json(res) as List).cast<Map<String, dynamic>>();
      chatHistory.replaceAll(items.reversed.map((item) => HistoryEntry(
            question: item['question'] as String,
            response: AskResponse.fromJson(item['response'] as Map<String, dynamic>),
            askedAt: DateTime.parse(item['asked_at'] as String).toLocal(),
          )));
    } catch (_) {
      // Signed in anyway; History shows what this session asks from now on
    }
  }

  static String _key(String email) => email.trim().toLowerCase();
}
