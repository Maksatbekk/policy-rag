import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:policy_assistant/app_state.dart';
import 'package:policy_assistant/main.dart';
import 'package:policy_assistant/models/ask_response.dart';
import 'package:policy_assistant/widgets/answer_card.dart';
import 'package:policy_assistant/widgets/app_buttons.dart';
import 'package:policy_assistant/widgets/glass_nav_bar.dart';
import 'package:policy_assistant/widgets/pressable.dart';
import 'package:policy_assistant/widgets/splash_overlay.dart';
import 'package:policy_assistant/screens/about_screen.dart';
import 'package:policy_assistant/screens/chat_screen.dart';
import 'package:policy_assistant/screens/history_screen.dart';
import 'package:policy_assistant/widgets/app_text_field.dart';

const _answer = {
  'answer': 'Graduate students should enroll in 9 credit hours to be full-time. [2]',
  'refused': false,
  'reason': null,
  'top_score': 0.76,
  'citations': [
    {'n': 2, 'section': '5.1.5 Course Load', 'pages': '61', 'chunk_id': 'nau-catalog-0104'},
  ],
};

/// Accounts on the fake backend: email -> (name, password). Cleared in setUp.
final _fakeAccounts = <String, ({String name, String password})>{};

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

/// Fake backend: /health is ok; accounts work; /ask fails while [failAsk] is true.
MockClient _backend({required bool Function() failAsk}) => MockClient((req) async {
      if (req.url.path == '/health') return http.Response('{"status": "ok"}', 200);
      if (req.url.path.startsWith('/auth/')) {
        final body = req.body.isEmpty ? <String, dynamic>{} : jsonDecode(req.body) as Map<String, dynamic>;
        final email = (body['email'] as String? ?? '').toLowerCase();
        if (req.url.path == '/auth/register') {
          if (_fakeAccounts.containsKey(email)) return _json({'detail': 'exists'}, 409);
          _fakeAccounts[email] = (name: body['name'] as String, password: body['password'] as String);
        } else if (req.url.path == '/auth/login') {
          if (_fakeAccounts[email]?.password != body['password']) return _json({'detail': 'wrong'}, 401);
        } else {
          return http.Response('', 204); // logout
        }
        final user = {'id': 1, 'email': email, 'name': _fakeAccounts[email]!.name};
        return _json({'token': 'token-$email', 'user': user}, req.url.path == '/auth/register' ? 201 : 200);
      }
      if (req.url.path == '/history') return req.method == 'GET' ? _json([]) : http.Response('', 204);
      if (failAsk()) throw http.ClientException('Connection refused');
      return http.Response.bytes(utf8.encode(jsonEncode(_answer)), 200);
    });

// All tabs stay mounted (crossfade), so scope lookups to the right place
Finder _tab(String label) => find.descendant(of: find.byType(GlassNavBar), matching: find.byTooltip(label));
// The tap area inside a tab (its semantics node; the Tooltip itself renders via an overlay)
Finder _tabTarget(String label) => find.descendant(of: _tab(label), matching: find.byType(Pressable));
Finder _inChat(Finder f) => find.descendant(of: find.byType(ChatScreen), matching: f);

/// The scroll view of the topmost screen (pushed routes come last in the tree).
Finder _topScrollable() =>
    find.descendant(of: find.byType(ListView).last, matching: find.byType(Scrollable)).first;

/// Scrolls the topmost screen until [f] is on screen (the test window is 800x600).
Future<void> _scrollTo(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(f, 150, scrollable: _topScrollable());
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await _scrollTo(tester, f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Fills the open auth form; fields in order (name,) email, password.
Future<void> _fill(WidgetTester tester, List<String> values) async {
  final fields = find.byType(AppTextField);
  for (var i = 0; i < values.length; i++) {
    await tester.enterText(find.descendant(of: fields.at(i), matching: find.byType(TextField)), values[i]);
  }
}

/// From the Ask tab: open the account page and create an account.
Future<void> _register(WidgetTester tester,
    {String name = 'Maksat Kanybek', String email = 'maksat@na.edu', String password = 'secret123'}) async {
  await tester.tap(find.byTooltip('Profile'));
  await tester.pumpAndSettle();
  await _tap(tester, find.widgetWithText(AppFilledButton, 'Create account'));
  await tester.pumpAndSettle();
  await _fill(tester, [name, email, password]);
  await _tap(tester, find.widgetWithText(AppFilledButton, 'Create account'));
  await tester.pumpAndSettle();
}

/// Alpha of each word of the answer on the Ask tab, in order.
List<double> _answerWordAlphas(WidgetTester tester) {
  final rich = tester.widget<RichText>(find
      .descendant(of: find.byType(AnswerCard), matching: find.byType(RichText))
      .first);
  final spans = <TextSpan>[];
  rich.text.visitChildren((span) {
    if (span is TextSpan && span.text != null && span.text!.trim().isNotEmpty) spans.add(span);
    return true;
  });
  return [for (final s in spans) s.style?.color?.a ?? 1];
}

void main() {
  setUp(() {
    chatHistory.clear();
    auth.reset();
    _fakeAccounts.clear();
    profile.value = const StudentProfile();
  });

  testWidgets('answer shows tappable sources and lands in History', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      await tester.tap(find.text('How many credits do I need to be full-time?'));
      await tester.pumpAndSettle();

      expect(_inChat(find.textContaining('9 credit hours')), findsOneWidget);
      // Source card opens the source sheet
      expect(find.text('p.61'), findsOneWidget);
      expect(find.text('§5.1.5 · NAU Catalog'), findsOneWidget);
      await tester.tap(find.text('Course Load'));
      await tester.pumpAndSettle();
      expect(find.text('Source [2]'), findsOneWidget);
      expect(find.text('nau-catalog-0104'), findsOneWidget);
      Navigator.of(tester.element(find.text('Source [2]'))).pop();
      await tester.pumpAndSettle();

      // So does the inline [2] pill
      await tester.tap(find.text('2').first);
      await tester.pumpAndSettle();
      expect(find.text('Source [2]'), findsOneWidget);
      Navigator.of(tester.element(find.text('Source [2]'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(_tab('History'));
      await tester.pumpAndSettle();
      expect(find.text('1 question'), findsOneWidget);
      await tester.tap(find.text('How many credits do I need to be full-time?').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('9 credit hours'), findsWidgets);
    }, () => _backend(failAsk: () => false));
  });

  test('source rows show the section name over where it sits', () {
    const course = Citation(n: 1, section: '5.1.5 Course Load', pages: '61');
    expect(course.title, 'Course Load');
    expect(course.subtitle, '§5.1.5 · NAU Catalog');

    const admissions = Citation(n: 2, section: '3 ADMISSIONS', pages: '24');
    expect(admissions.title, 'Admissions');
    expect(admissions.subtitle, '§3 · NAU Catalog');

    const calendar = Citation(
      n: 3,
      section: '1 Graduate Academic Calendar — Fall 2026 (Aug 19 - Dec 4) — Fall 1 session (Aug 19 - Oct 9)',
      pages: '11',
    );
    expect(calendar.title, 'Fall 2026 · Fall 1 session');
    expect(calendar.subtitle, 'Graduate Calendar');
  });

  testWidgets('a new answer writes itself in word by word, then shows fully', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      await tester.tap(find.text('How many credits do I need to be full-time?'));
      await tester.pump(); // request sent
      await tester.pump(); // answer arrives
      await tester.pump(const Duration(milliseconds: 120));

      final mid = _answerWordAlphas(tester);
      expect(mid.first, greaterThan(0));
      expect(mid.last, lessThan(mid.first)); // later words are still fading in
      expect(mid.last, lessThan(1));

      await tester.pumpAndSettle();
      expect(_answerWordAlphas(tester).every((a) => a == 1), isTrue);
      expect(find.text('Sources'.toUpperCase()), findsOneWidget);
    }, () => _backend(failAsk: () => false));
  });

  testWidgets('with reduce motion the answer appears at once', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: PolicyApp(),
      ));
      await tester.tap(find.text('How many credits do I need to be full-time?'));
      await tester.pump();
      await tester.pump();
      expect(_answerWordAlphas(tester).every((a) => a == 1), isTrue);
    }, () => _backend(failAsk: () => false));
  });

  testWidgets('question field stops at 500 characters and shows a counter near it', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      final field = _inChat(find.byType(TextField));

      await tester.enterText(field, 'a' * 350);
      await tester.pump();
      expect(_inChat(find.textContaining('/500')), findsNothing);

      await tester.enterText(field, 'a' * 450);
      await tester.pump();
      expect(_inChat(find.text('450/500')), findsOneWidget);

      await tester.enterText(field, 'a' * 600);
      await tester.pump();
      expect(tester.widget<TextField>(field).controller!.text.length, 500);
      expect(_inChat(find.text('500/500')), findsOneWidget);
    }, () => _backend(failAsk: () => false));
  });

  testWidgets('refusal shows the not-in-catalog card without sources', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      await tester.enterText(find.byType(TextField), 'Where is the best pizza?');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(_inChat(find.text('Not in the catalog')), findsOneWidget);
      expect(_inChat(find.text("Try rephrasing, or contact the Registrar's Office.")), findsOneWidget);
      expect(_inChat(find.text('SOURCES')), findsNothing);
    }, () => MockClient((req) async => http.Response(
          jsonEncode({
            'answer': "I couldn't find this in the catalog.",
            'refused': true,
            'reason': 'low_retrieval_score',
            'top_score': 0.2,
            'citations': [],
          }),
          200,
        )));
  });

  testWidgets('server down shows error, Retry recovers', (tester) async {
    var down = true;
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      AppIconButton send() => tester.widget(find.widgetWithIcon(AppIconButton, Icons.arrow_upward));
      expect(send().onTap, isNull); // empty field
      await tester.enterText(find.byType(TextField), 'What is the GPA rule?');
      await tester.pump();
      expect(send().onTap, isNotNull);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(find.textContaining("Can't reach the server"), findsOneWidget);
      expect(chatHistory.entries, isEmpty);

      down = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(_inChat(find.textContaining("Can't reach the server")), findsNothing);
      expect(_inChat(find.textContaining('9 credit hours')), findsOneWidget);
      expect(_inChat(find.text('What is the GPA rule?')), findsOneWidget); // question not duplicated
      expect(chatHistory.entries, hasLength(1));
    }, () => _backend(failAsk: () => down));
  });

  testWidgets('About hides a healthy server and switches theme', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      await tester.tap(_tab('About'));
      await tester.pumpAndSettle();
      // A reachable server needs no status row
      expect(find.text("Can't reach the server"), findsNothing);
      expect(find.text('STATUS'), findsNothing);

      // Scroll to the end so the Theme row is clear of the floating tab bar
      await tester.fling(
        find.descendant(of: find.byType(AboutScreen), matching: find.byType(Scrollable)).first,
        const Offset(0, -3000),
        3000,
      );
      await tester.pumpAndSettle();
      expect(find.text('APPEARANCE'), findsNothing);
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(themeMode.value, ThemeMode.dark);
      expect(Theme.of(tester.element(find.text('Theme'))).brightness, Brightness.dark);
      themeMode.value = ThemeMode.system;
      await tester.pumpAndSettle();

      await tester.tap(find.text('Licenses'));
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
    }, () => _backend(failAsk: () => false));
  });

  testWidgets('About warns only when the server is down, and Check again recovers', (tester) async {
    var up = false;
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      await tester.tap(_tab('About'));
      await tester.pumpAndSettle();
      expect(find.text("Can't reach the server"), findsOneWidget);

      up = true;
      await tester.tap(find.text('Check again'));
      await tester.pumpAndSettle();
      expect(find.text("Can't reach the server"), findsNothing);
    }, () => MockClient((req) async {
          if (!up) throw http.ClientException('Connection refused');
          return http.Response('{"status": "ok"}', 200);
        }));
  });

  testWidgets('signed out, the account page offers register and log in', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Your account'), findsOneWidget);
      expect(find.widgetWithText(AppFilledButton, 'Create account'), findsOneWidget);
      expect(find.widgetWithText(AppTextButton, 'Log in'), findsOneWidget);
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Your activity'), findsOneWidget); // benefit row, not the stats

      // Switch between the two forms
      await _tap(tester, find.widgetWithText(AppTextButton, 'Log in'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppFilledButton, 'Log in'), findsOneWidget);
      await _tap(tester, find.widgetWithText(AppTextButton, 'Create account'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppFilledButton, 'Create account'), findsOneWidget);
      expect(find.byType(AppTextField), findsNWidgets(3));
    }, () => _backend(failAsk: () => false));
  });

  testWidgets('register validates fields, then signs in and shows the profile', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      await _tap(tester, find.widgetWithText(AppFilledButton, 'Create account'));
      await tester.pumpAndSettle();

      // Empty submit: an error under every field, still signed out
      await _tap(tester, find.widgetWithText(AppFilledButton, 'Create account'));
      await tester.pump();
      expect(find.text('Enter your name'), findsOneWidget);
      expect(find.text('Enter your email'), findsOneWidget);
      expect(find.text('Enter your password'), findsOneWidget);

      await _fill(tester, ['Maksat Kanybek', 'not-an-email', 'short']);
      await tester.pump();
      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(find.text('Use at least 8 characters'), findsOneWidget);
      expect(auth.isSignedIn, isFalse);

      await _fill(tester, ['Maksat Kanybek', 'maksat@na.edu', 'secret123']);
      await _tap(tester, find.widgetWithText(AppFilledButton, 'Create account'));
      await tester.pumpAndSettle();
      expect(auth.currentUser?.email, 'maksat@na.edu');
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Maksat Kanybek'), findsWidgets);
      expect(find.text('MK'), findsWidgets);
      await _scrollTo(tester, find.text('maksat@na.edu'));
      expect(find.text('maksat@na.edu'), findsOneWidget);

      // The same email can't register twice
      auth.logOut();
      await tester.pumpAndSettle();
      await _tap(tester, find.widgetWithText(AppFilledButton, 'Create account'));
      await tester.pumpAndSettle();
      await _fill(tester, ['Someone Else', 'Maksat@NA.edu', 'another123']);
      await _tap(tester, find.widgetWithText(AppFilledButton, 'Create account'));
      await tester.pumpAndSettle();
      expect(find.textContaining('already exists'), findsOneWidget);
      expect(auth.isSignedIn, isFalse);
    }, () => _backend(failAsk: () => false));
  });

  testWidgets('log out clears the profile; log in restores it', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      await _register(tester);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'MS Computer Science');
      await _tap(tester, find.widgetWithText(AppFilledButton, 'Save'));
      await tester.pumpAndSettle();

      await _tap(tester, find.text('Log out'));
      await tester.pumpAndSettle();
      expect(find.text('Log out?'), findsOneWidget);
      await _tap(tester, find.widgetWithText(AppTextButton, 'Log out'));
      await tester.pumpAndSettle();
      expect(auth.isSignedIn, isFalse);
      expect(find.text('Your account'), findsOneWidget);
      expect(profile.value.name, isEmpty);

      // Wrong password
      await _tap(tester, find.widgetWithText(AppTextButton, 'Log in'));
      await tester.pumpAndSettle();
      await _fill(tester, ['maksat@na.edu', 'wrongpass']);
      await _tap(tester, find.widgetWithText(AppFilledButton, 'Log in'));
      await tester.pumpAndSettle();
      expect(find.text('Email or password is incorrect.'), findsOneWidget);
      expect(auth.isSignedIn, isFalse);

      // Right password: back on the profile, details restored
      await _fill(tester, ['maksat@na.edu', 'secret123']);
      await _tap(tester, find.widgetWithText(AppFilledButton, 'Log in'));
      await tester.pumpAndSettle();
      expect(auth.isSignedIn, isTrue);
      expect(find.text('MS Computer Science'), findsWidgets);
      expect(profile.value.name, 'Maksat Kanybek');
    }, () => _backend(failAsk: () => false));
  });

  testWidgets('profile button opens profile; edits show in avatar and greeting', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp());
      await _register(tester, name: 'Someone');
      expect(find.text('Someone'), findsWidgets);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Maksat Kanybek');
      await tester.enterText(find.byType(TextField).last, 'MS Computer Science');
      await tester.tap(find.text("Master's"));
      await tester.tap(find.text('Full-time'));
      await tester.pump();
      await tester.tap(find.widgetWithText(AppFilledButton, 'Save'));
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

  group('glass tab bar never hides content', () {
    // iPhone 17 Pro: 402x874 logical, 34px home-indicator inset
    void phone(WidgetTester tester, {double keyboard = 0}) {
      tester.view.physicalSize = const Size(1206, 2622);
      tester.view.devicePixelRatio = 3;
      // Like iOS: the bottom safe-area padding is consumed while the keyboard is up
      final padding = FakeViewPadding(top: 62 * 3, bottom: keyboard > 0 ? 0 : 34 * 3);
      tester.view.padding = padding;
      tester.view.viewPadding = FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
      addTearDown(tester.view.reset);
    }

    double barTop(WidgetTester tester) => tester.getRect(find.byType(BackdropFilter)).top;

    Future<void> scrollToEnd(WidgetTester tester, Type screen) async {
      final list = find.descendant(of: find.byType(screen), matching: find.byType(Scrollable)).first;
      await tester.fling(list, const Offset(0, -3000), 3000);
      await tester.pumpAndSettle();
    }

    testWidgets('Ask input sits above the bar', (tester) async {
      phone(tester);
      await tester.pumpWidget(const PolicyApp());
      await tester.pumpAndSettle();
      expect(barTop(tester), lessThan(874 - 34)); // floats above the home indicator
      expect(tester.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(barTop(tester)));
    });

    testWidgets('History and About scroll their last item clear of the bar', (tester) async {
      phone(tester);
      for (var i = 0; i < 12; i++) {
        chatHistory.add(HistoryEntry(
          question: 'Question $i',
          response: const AskResponse(answer: 'Answer', refused: false, reason: null, citations: []),
          askedAt: DateTime.now(),
        ));
      }
      await tester.pumpWidget(const PolicyApp());

      await tester.tap(_tab('History'));
      await tester.pumpAndSettle();
      await scrollToEnd(tester, HistoryScreen);
      final historyFooter = find.text('History is kept on this device until you close the app.');
      expect(tester.getRect(historyFooter).bottom, lessThanOrEqualTo(barTop(tester)));

      await tester.tap(_tab('About'));
      await tester.pumpAndSettle();
      await scrollToEnd(tester, AboutScreen);
      final aboutFooter = find.textContaining('Not official advice');
      expect(tester.getRect(aboutFooter).bottom, lessThanOrEqualTo(barTop(tester)));
    });

    testWidgets('keyboard open: bar hidden and leaves no gap', (tester) async {
      phone(tester, keyboard: 336);
      await tester.pumpWidget(const PolicyApp());
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(GlassNavBar)).height, 0);
      final input = tester.getRect(find.byType(TextField));
      final note = tester.getRect(find.textContaining('personal information'));
      expect(note.bottom, lessThanOrEqualTo(874 - 336));
      expect(note.bottom, greaterThan(874 - 336 - 40)); // privacy note sits right on the keyboard
      expect(input.bottom, lessThanOrEqualTo(note.top));
      expect(input.bottom, greaterThan(note.top - 40)); // with the field just above it
    });
  });

  testWidgets('History groups by day and search filters rows', (tester) async {
    AskResponse answer(String text) =>
        AskResponse(answer: text, refused: false, reason: null, citations: const []);
    final now = DateTime.now();
    chatHistory
      ..add(HistoryEntry(
          question: 'Old GPA question', response: answer('GPA'), askedAt: now.subtract(const Duration(days: 5))))
      ..add(HistoryEntry(question: 'Credit load question', response: answer('9 credits'), askedAt: now));
    await tester.pumpWidget(const PolicyApp());
    await tester.tap(_tab('History'));
    await tester.pumpAndSettle();

    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('LAST 7 DAYS'), findsOneWidget);
    expect(find.text('2 questions'), findsOneWidget);
    expect(find.textContaining('0 sources'), findsNWidgets(2));

    await tester.enterText(find.descendant(of: find.byType(HistoryScreen), matching: find.byType(TextField)), 'gpa');
    await tester.pumpAndSettle();
    expect(find.text('1 of 2 questions'), findsOneWidget);
    expect(find.text('Old GPA question'), findsOneWidget);
    expect(find.text('Credit load question'), findsNothing);
    expect(find.text('TODAY'), findsNothing);

    // Clear button resets the search
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('2 questions'), findsOneWidget);
    expect(find.text('Credit load question'), findsOneWidget);
  });

  testWidgets('tab bar is icon-only but labelled for screen readers, with 48px targets', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const PolicyApp());
    await tester.pumpAndSettle();
    for (final label in ['Ask', 'History', 'About']) {
      expect(find.descendant(of: find.byType(GlassNavBar), matching: find.text(label)), findsNothing);
      final size = tester.getSize(_tabTarget(label));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(
        tester.getSemantics(_tabTarget(label)),
        isSemantics(label: label, isButton: true, isSelected: label == 'Ask'),
      );
    }
    await tester.tap(_tab('History'));
    await tester.pumpAndSettle();
    expect(tester.getSemantics(_tabTarget('History')), isSemantics(label: 'History', isSelected: true));
    expect(tester.getSemantics(_tabTarget('Ask')), isSemantics(label: 'Ask', isSelected: false));
    semantics.dispose();
  });

  testWidgets('every tap across the tab bar selects the tab under it', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const PolicyApp());
    await tester.pumpAndSettle();
    final bar = tester.getRect(find.byType(BackdropFilter));
    expect(bar.height, 68);
    expect(bar.width, 3 * 84 + 2 * 10);
    expect(tester.getSize(_tabTarget('History')), const Size(84, 68));
    expect(tester.getSize(_tabTarget('Ask')), const Size(94, 68)); // edge cells cover the side padding

    const labels = ['Ask', 'History', 'About'];
    // 13 points from the very left edge to the very right edge, including cell boundaries
    for (var k = 0; k <= 12; k++) {
      final x = bar.left + 1 + (bar.width - 2) * k / 12;
      await tester.tapAt(Offset(x, bar.center.dy));
      await tester.pumpAndSettle();
      final expected = labels[((x - bar.left - 10) / 84).floor().clamp(0, 2)];
      expect(tester.getSemantics(_tabTarget(expected)), isSemantics(isSelected: true),
          reason: 'tap at x=${(x - bar.left).toStringAsFixed(1)} should select $expected');
    }
    semantics.dispose();
  });

  testWidgets('launch splash shows the university logo, then hands off to the app', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const PolicyApp(showSplash: true));
      expect(find.bySemanticsLabel('North American University, Graduate Policy Assistant'), findsOneWidget);
      expect(find.descendant(of: find.byType(SplashOverlay), matching: find.byType(Image)).evaluate().length,
          greaterThanOrEqualTo(2)); // shield + wordmark (the app underneath has its own images)
      expect(find.image(const AssetImage('assets/branding/wordmark.png')), findsOneWidget);

      // Still up partway through
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.text('Graduate Policy Assistant'), findsOneWidget);

      // Gone after the hold plus the fade-out
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pumpAndSettle();
      expect(find.text('Graduate Policy Assistant'), findsNothing);
      expect(find.byType(SplashOverlay), findsOneWidget); // stays as a passthrough wrapper
      await tester.tap(find.text('How many credits do I need to be full-time?'));
      await tester.pumpAndSettle();
      expect(_inChat(find.textContaining('9 credit hours')), findsOneWidget);
    }, () => _backend(failAsk: () => false));
  });

  testWidgets('launch splash with reduce motion holds still, then cuts to the app', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: PolicyApp(showSplash: true),
      ));
      await tester.pump();
      expect(find.text('Graduate Policy Assistant'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pump();
      expect(find.text('Graduate Policy Assistant'), findsNothing);
      expect(find.text('How many credits do I need to be full-time?'), findsOneWidget);
    }, () => _backend(failAsk: () => false));
  });
}
