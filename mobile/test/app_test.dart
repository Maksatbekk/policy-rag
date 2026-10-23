import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:policy_assistant/app_state.dart';
import 'package:policy_assistant/main.dart';
import 'package:policy_assistant/screens/about_screen.dart';

const _answer = {
  'answer': 'Graduate students should enroll in 9 credit hours to be full-time. [2]',
  'refused': false,
  'reason': null,
  'top_score': 0.76,
  'citations': [
    {'n': 2, 'section': '5.1.5 Course Load', 'pages': '61', 'chunk_id': 'nau-catalog-0104'},
  ],
};

/// Fake backend: /health is ok; /ask fails while [failAsk] is true.
MockClient _backend({required bool Function() failAsk}) => MockClient((req) async {
      if (req.url.path == '/health') return http.Response('{"status": "ok"}', 200);
      if (failAsk()) throw http.ClientException('Connection refused');
      return http.Response.bytes(utf8.encode(jsonEncode(_answer)), 200);
    });

void main() {
  setUp(() {
    chatHistory.clear();
    profile.value = const StudentProfile();
  });

  testWidgets('answer shows tappable sources and lands in History', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      await tester.tap(find.text('How many credits do I need to be full-time?'));
      await tester.pumpAndSettle();

      expect(find.textContaining('9 credit hours'), findsOneWidget);
      await tester.tap(find.text('[2] NAU Catalog §5.1.5 Course Load · p.61'));
      await tester.pumpAndSettle();
      expect(find.text('Source [2]'), findsOneWidget);
      expect(find.text('nau-catalog-0104'), findsOneWidget);
      Navigator.of(tester.element(find.text('Source [2]'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('1 question'), findsOneWidget);
      await tester.tap(find.text('How many credits do I need to be full-time?').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('9 credit hours'), findsWidgets);
    }, () => _backend(failAsk: () => false));
  });

  testWidgets('server down shows error, Retry recovers', (tester) async {
    var down = true;
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      await tester.enterText(find.byType(TextField), 'What is the GPA rule?');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(find.textContaining("Can't reach the server"), findsOneWidget);
      expect(chatHistory.entries, isEmpty);

      down = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.textContaining("Can't reach the server"), findsNothing);
      expect(find.textContaining('9 credit hours'), findsOneWidget);
      expect(find.text('What is the GPA rule?'), findsOneWidget); // question not duplicated
      expect(chatHistory.entries, hasLength(1));
    }, () => _backend(failAsk: () => down));
  });

  testWidgets('About shows server status and switches theme', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();
      expect(find.text('Server connected'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Theme'),
        200,
        scrollable: find.descendant(of: find.byType(AboutScreen), matching: find.byType(Scrollable)),
      );
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(themeMode.value, ThemeMode.dark);
      expect(Theme.of(tester.element(find.text('Theme'))).brightness, Brightness.dark);
      themeMode.value = ThemeMode.system;
    }, () => _backend(failAsk: () => false));
  });

  testWidgets('profile button opens profile; edits show in avatar and greeting', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Graduate student'), findsOneWidget);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Maksat Kanybek');
      await tester.enterText(find.byType(TextField).last, 'MS Computer Science');
      await tester.tap(find.text("Master's"));
      await tester.tap(find.text('Full-time'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('Maksat Kanybek'), findsWidgets);
      expect(find.text("MS Computer Science · Master's"), findsOneWidget);
      expect(profile.value.enrollment, Enrollment.fullTime);
      expect(find.text('MK'), findsWidgets);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Hi Maksat, ask about NAU graduate policies'), findsOneWidget);
    }, () => _backend(failAsk: () => false));
  });
}
