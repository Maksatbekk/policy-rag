class Citation {
  const Citation({required this.n, required this.section, required this.pages, this.chunkId});

  final int n;
  final String section;
  final String pages;
  final String? chunkId;

  factory Citation.fromJson(Map<String, dynamic> json) => Citation(
        n: json['n'] as int,
        section: json['section'] as String,
        pages: json['pages'] as String,
        chunkId: json['chunk_id'] as String?,
      );

  /// "1 Graduate Academic Calendar — Fall 2026 (...) — Fall 1 session (...)"
  ///   -> "Graduate Calendar · Fall 2026 · Fall 1 session · p.11"
  String get label {
    final pageText = pages.isEmpty ? '' : ' · p.$pages';
    if (section.startsWith('1 Graduate Academic Calendar')) {
      final parts = section
          .split(' — ')
          .skip(1)
          .map((p) => p.replaceAll(RegExp(r'\s*\(.*?\)'), '').trim());
      return 'Graduate Calendar · ${parts.join(' · ')}$pageText';
    }
    return 'NAU Catalog §$section$pageText';
  }

  bool get _isCalendar => section.startsWith('1 Graduate Academic Calendar');

  /// Main line of a source row: the section's name.
  ///   "5.1.5 Course Load" -> "Course Load", "3 ADMISSIONS" -> "Admissions",
  ///   calendar sections -> "Fall 2026 · Fall 1 session"
  String get title {
    if (_isCalendar) {
      return section
          .split(' — ')
          .skip(1)
          .map((p) => p.replaceAll(RegExp(r'\s*\(.*?\)'), '').trim())
          .join(' · ');
    }
    final name = RegExp(r'^[\d.]+\s+(.*)$').firstMatch(section)?.group(1) ?? section;
    return _isAllCaps(name) ? _titleCase(name) : name;
  }

  /// Second line: where the section sits. "§5.1.5 · NAU Catalog" or "Graduate Calendar".
  String get subtitle {
    if (_isCalendar) return 'Graduate Calendar';
    final number = RegExp(r'^([\d.]+)\s').firstMatch(section)?.group(1);
    return number == null ? 'NAU Catalog' : '§$number · NAU Catalog';
  }

  static bool _isAllCaps(String s) => s.length > 3 && s == s.toUpperCase() && s != s.toLowerCase();

  static String _titleCase(String s) => s
      .toLowerCase()
      .split(' ')
      .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}

class AskResponse {
  const AskResponse({
    required this.answer,
    required this.refused,
    required this.reason,
    required this.citations,
  });

  final String answer;
  final bool refused;
  final String? reason;
  final List<Citation> citations;

  factory AskResponse.fromJson(Map<String, dynamic> json) => AskResponse(
        answer: json['answer'] as String,
        refused: json['refused'] as bool,
        reason: json['reason'] as String?,
        citations: (json['citations'] as List)
            .map((c) => Citation.fromJson(c as Map<String, dynamic>))
            .toList(),
      );
}
