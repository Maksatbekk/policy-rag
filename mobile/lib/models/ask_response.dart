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
