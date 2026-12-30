import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/models/question.dart';
import 'package:upsc_question_bank/models/session.dart';
import 'package:upsc_question_bank/screens/practice_screen.dart';
import 'package:upsc_question_bank/widgets/practice_design.dart';

class _TestSession extends PracticeSession {
  _TestSession() : super('practice-ui-test');
  int submissions = 0;

  @override
  Future<void> answer(Question q, int index) async {
    submissions++;
    answers[q.id] = AnswerResult(index, 0, index == 0, 'Sample explanation');
    notifyListeners();
  }
}

const _questions = [
  Question('q1', 'Indian Polity', null, 'पुढीलपैकी कोणते विधान योग्य आहे?',
    ['1) पहिले विधान', '2) दुसरे विधान', '3) तिसरे विधान', '4) चौथे विधान'],
    ['a','b','c','d'], false, 'medium', 'Topic'),
  Question('q2', 'Indian Polity', null, 'Second question',
    ['First option', 'Second option'], ['e','f'], false, 'easy', 'Topic'),
];

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Compact practice UI keeps grading and jump navigation at narrow width ($brightness)',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final session = _TestSession();
      addTearDown(session.dispose);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness, useMaterial3: true),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.5)),
          child: child!,
        ),
        home: PracticeScreen(items: _questions, session: session, topicMode: true),
      ));
      expect(find.text('Question 1 of 2'), findsOneWidget);
      expect(find.text('1) पहिले विधान'), findsOneWidget);
      expect(find.text('A'), findsNothing);
      final option = find.byKey(const ValueKey('practice-option-1'));
      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pumpAndSettle();
      expect(session.submissions, 1);
      expect(session.answers['q1']?.isCorrect, isFalse);
      expect(tester.widget<PracticeOptionTile>(
        find.byKey(const ValueKey('practice-option-1')),
      ).state, PracticeOptionState.incorrect);
      expect(find.text('Next Question'), findsOneWidget);
      final picker = find.byKey(const ValueKey('practice-question-picker'));
      await tester.ensureVisible(picker);
      await tester.tap(picker);
      await tester.pumpAndSettle();
      expect(find.text('Jump to question'), findsOneWidget);
      expect(find.byTooltip('Question 1, Incorrect'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('practice-jump-1')));
      await tester.pumpAndSettle();
      expect(find.text('Question 2 of 2'), findsOneWidget);
      expect(find.text('First option'), findsOneWidget);
      await tester.tap(find.byTooltip('Previous'));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 2'), findsOneWidget);
      expect(session.submissions, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Non-topic practice selects without automatically submitting', (tester) async {
    final session = _TestSession();
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home: PracticeScreen(
      items: _questions, session: session,
    )));
    final submit = find.byKey(const ValueKey('practice-primary'));
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('practice-option-0')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    expect(session.submissions, 0);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Question 2 of 2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('practice-question-picker')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Question 1, Skipped'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Accuracy is calculated only from submitted answers', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: PracticeResultSummary(
      correct: 1, incorrect: 1, remaining: 3,
    ))));
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('2 of 5 submitted'), findsOneWidget);
  });
}
