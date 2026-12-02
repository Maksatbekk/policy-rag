import 'package:flutter/material.dart';

import 'models/ask_response.dart';
import 'services/auth_service.dart';

/// One answered question, kept for the History tab.
class HistoryEntry {
  const HistoryEntry({
    required this.question,
    required this.response,
    required this.askedAt,
  });

  final String question;
  final AskResponse response;
  final DateTime askedAt;
}

/// In-memory history: lives until the app is closed (no persistence yet).
class ChatHistory extends ChangeNotifier {
  final _entries = <HistoryEntry>[];

  /// Newest first.
  List<HistoryEntry> get entries => _entries.reversed.toList(growable: false);

  void add(HistoryEntry entry) {
    _entries.add(entry);
    notifyListeners();
  }

  void clear() {
    _entries.clear();
    notifyListeners();
  }

  /// Replaces everything, oldest first (an account's saved history after log in).
  void replaceAll(Iterable<HistoryEntry> entries) {
    _entries
      ..clear()
      ..addAll(entries);
    notifyListeners();
  }
}

enum DegreeLevel {
  masters("Master's"),
  doctoral('Doctoral'),
  certificate('Graduate certificate');

  const DegreeLevel(this.label);
  final String label;
}

enum Enrollment {
  fullTime('Full-time'),
  partTime('Part-time');

  const Enrollment(this.label);
  final String label;
}

/// What the student tells us about themselves. Stays on the device (in memory)
/// and is never sent to the backend.
class StudentProfile {
  const StudentProfile({this.name = '', this.program = '', this.degree, this.enrollment});

  final String name;
  final String program;
  final DegreeLevel? degree;
  final Enrollment? enrollment;

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  /// "MK" for "Maksat Kanybek"; empty when no name is set.
  String get initials => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .take(2)
      .map((w) => w[0].toUpperCase())
      .join();
}

final chatHistory = ChatHistory();
final profile = ValueNotifier(const StudentProfile());
final themeMode = ValueNotifier(ThemeMode.system);

/// Who is signed in. Logging in restores that account's profile; logging out clears it.
final auth = AuthService(profile);
