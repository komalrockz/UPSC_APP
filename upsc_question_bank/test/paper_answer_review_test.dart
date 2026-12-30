import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/models/question.dart';
import 'package:upsc_question_bank/models/question_paper.dart';
import 'package:upsc_question_bank/models/session.dart';
import 'package:upsc_question_bank/screens/paper_test_screen.dart';
import 'package:upsc_question_bank/widgets/practice_design.dart';

const questions = [
  Question('q1', 'History', null, 'Which timeline is correct?',
    ['First option', 'Second option'], ['a','b'], false, 'medium', 'Topic'),
  Question('q2', 'History', null, 'Choose a valid statement.',
    ['First option', 'Second option'], ['c','d'], false, 'easy', 'Topic'),
  Question('q3', 'History', null, 'भारतीय इतिहासाचा पुढील प्रश्न',
    ['पहिला पर्याय', 'दुसरा पर्याय'], ['e','f'], false, 'easy', 'Topic'),
  Question('q4', 'History', null, 'Another unanswered question',
    ['First option', 'Second option'], ['g','h'], false, 'easy', 'Topic'),
];

PaperRun completedRun() {
  final start = DateTime.utc(2026, 12, 30);
  final run = PaperRun(
    QuestionPaper(const ExamOccurrence('exam', 'Review demo', 2026, true), questions, 0, 0),
    startedAt: start,
  );
  run.choose(questions[0], 1, start);
  run.choose(questions[1], 0, start);
  run.freeze(start.add(const Duration(seconds: 12)));
  run.record(questions[0], const AnswerResult(1, 0, false, 'The first option is correct.'));
  run.record(questions[1], const AnswerResult(0, 0, true, 'Explanation.'));
  return run;
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Answer review filters and unanswered navigation at narrow width ($brightness)',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final run = completedRun();
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness, useMaterial3: true),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.4)),
          child: child!,
        ),
        home: PaperAnswerSheet(run: run),
      ));
      expect(find.text('1 / 4'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('review-filter-unanswered')));
      await tester.tap(find.byKey(const ValueKey('review-filter-unanswered')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('review-question-0')), findsNothing);
      final row = find.byKey(const ValueKey('review-question-2'));
      await tester.scrollUntilVisible(row, 100);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text('Question 3 of 4'), findsOneWidget);
      expect(find.byType(PracticeOptionTile), findsWidgets);
      for (final tile in tester.widgetList<PracticeOptionTile>(find.byType(PracticeOptionTile))) {
        expect(tile.state, PracticeOptionState.idle);
        expect(tile.locked, isTrue);
      }
      await tester.tap(find.byKey(const ValueKey('review-next')));
      await tester.pumpAndSettle();
      expect(find.text('Question 4 of 4'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('review-next')));
      await tester.pumpAndSettle();
      expect(find.text('Answer Sheet'), findsOneWidget);
      expect(run.correct, 1);
      expect(run.incorrect, 1);
      expect(run.unattempted, 2);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Incorrect filter shows only wrong questions', (tester) async {
    await tester.pumpWidget(MaterialApp(home: PaperAnswerSheet(run: completedRun())));
    await tester.tap(find.byKey(const ValueKey('review-filter-incorrect')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('review-question-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('review-question-1')), findsNothing);
    expect(find.byKey(const ValueKey('review-question-2')), findsNothing);
    expect(find.byKey(const ValueKey('review-question-3')), findsNothing);
  });

  testWidgets('Incomplete test cannot expose answers', (tester) async {
    final run = PaperRun(
      QuestionPaper(const ExamOccurrence('exam', 'Review demo', 2026, true), questions, 0, 0),
      startedAt: DateTime.utc(2026, 12, 30),
    );
    await tester.pumpWidget(MaterialApp(home: PaperAnswerSheet(run: run)));
    expect(find.text('Complete the test submission before reviewing answers.'), findsOneWidget);
    expect(find.byType(PracticeOptionTile), findsNothing);
  });
}
