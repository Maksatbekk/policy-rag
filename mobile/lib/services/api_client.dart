import 'dart:convert';
import 'dart:io' show Platform;

import 'package:http/http.dart' as http;

import '../models/ask_response.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({String? baseUrl}) : baseUrl = baseUrl ?? _defaultBaseUrl();

  final String baseUrl;

  // iOS simulator shares the Mac's network; the Android emulator reaches the Mac at 10.0.2.2
  static String _defaultBaseUrl() =>
      Platform.isAndroid ? 'http://10.0.2.2:8000' : 'http://localhost:8000';

  Future<AskResponse> ask(String question) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/ask'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'question': question}),
        )
        .timeout(const Duration(seconds: 30));

    if (res.statusCode != 200) {
      throw ApiException('Server error (${res.statusCode})');
    }
    // Decode bytes as UTF-8 so curly quotes and dashes from the catalog display correctly
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return AskResponse.fromJson(json);
  }

  /// True when GET /health answers {"status": "ok"}; never throws.
  Future<bool> health() async {
    try {
      final res =
          await http.get(Uri.parse('$baseUrl/health')).timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return false;
      return (jsonDecode(res.body) as Map<String, dynamic>)['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }
}
