import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/models/daily_test.dart';
import 'package:upsc_question_bank/models/daily_test_attempt.dart';
import 'package:upsc_question_bank/models/question.dart';
import 'package:upsc_question_bank/models/question_paper.dart';
import 'package:upsc_question_bank/models/session.dart';
import 'package:upsc_question_bank/widgets/daily_attempt_card.dart';
import 'package:upsc_question_bank/widgets/learning_grid.dart';

void main() {
  testWidgets('subject list has no search and retains navigation', (tester) async {
    String? selected;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SubjectList(
      subjects: const ['History', 'Polity'],
      onSelect: (subject) => selected = subject,
    ))));
    expect(find.byType(TextFormField), findsNothing);
    expect(find.byIcon(Icons.search), findsNothing);
    expect(find.text('History'), findsOneWidget);
    await tester.tap(find.text('Polity'));
    expect(selected, 'Polity');
  });

  for (final brightness in Brightness.values) {
    testWidgets('result card adapts to narrow viewport in $brightness', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      const testData = DailyTest(id: 'test', date: '2026-12-19',
        subjectId: 's', subject: 'History', title: 'Daily practice test',
        durationMinutes: 25, demo: true, premium: false, released: true);
      const first = Question('q1','History',null,'First question',['A','B'],['a','b'],
        false,'easy','Topic',[], 's');
      const second = Question('q2','History',null,'Second question',['A','B'],['c','d'],
        false,'easy','Topic',[], 's');
      final start = DateTime.utc(2026,12,19,5);
      final run = PaperRun(
        buildDailyPaper(testData, [const DailyLink(1,'q1'), const DailyLink(2,'q2')],
          [first, second], premium: false),
        startedAt: start, duration: const Duration(minutes:25));
      run.choose(first, 0, start);
      run.freeze(start.add(const Duration(seconds:45)));
      run.record(first, const AnswerResult(0,0,true,'Explanation'));
      final attempt = DailyTestAttempt(testData, run, start.add(const Duration(seconds:46)));
      var reviewed = false;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.5)),
          child: child!,
        ),
        home: Scaffold(body: ListView(padding: const EdgeInsets.all(16), children: [
          DailyAttemptCard(attempt: attempt, onReview: () => reviewed = true),
        ])),
      ));
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('Correct'), findsOneWidget);
      expect(find.text('Incorrect'), findsOneWidget);
      expect(find.text('Skipped'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('View result'), 100);
      await tester.tap(find.text('View result'));
      expect(reviewed, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
