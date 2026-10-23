import 'ask_response.dart';

class ChatMessage {
  ChatMessage.user(this.text)
      : isUser = true, citations = const [], refused = false, isError = false, retryQuestion = null;
  ChatMessage.assistant(AskResponse r)
      : text = r.answer, isUser = false, citations = r.citations, refused = r.refused, isError = false,
        retryQuestion = null;
  ChatMessage.error(this.text, {required String this.retryQuestion})
      : isUser = false, citations = const [], refused = false, isError = true;

  final String text;
  final bool isUser;
  final List<Citation> citations;
  final bool refused;
  final bool isError;

  /// For error messages: the question to send again on Retry.
  final String? retryQuestion;
}
