import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/models/question.dart';
import 'package:upsc_question_bank/models/question_paper.dart';
import 'package:upsc_question_bank/models/session.dart';
import 'package:upsc_question_bank/screens/question_papers_screen.dart';
import 'package:upsc_question_bank/screens/paper_test_screen.dart';

const exam=ExamOccurrence('e','Combined Pre',2026,true);
const item=Question('q','History',2026,'Test prompt',['A','B'],['a','b'],false,'easy','Topic',[exam]);
void main() {
  testWidgets('year and examination navigation reaches instructions', (tester) async {
    final session=PracticeSession('test')..loading=false..questions=[item];
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home: QuestionPapersScreen(session:session)));
    await tester.tap(find.text('2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Combined Pre'));
    await tester.pumpAndSettle();
    expect(find.text('Test Instructions'),findsOneWidget);
    expect(find.text('Demo practice — not an original previous-year paper.'),findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('choosing an answer does not call the grading API or display explanations', (tester) async {
    final session=PracticeSession('test')..loading=false..questions=[item];
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home:PaperTestScreen(
      session:session,paper:QuestionPaper(exam,[item],0,0),
    )));
    await tester.tap(find.text('A'));
    await tester.pump();
    expect(find.text('1 / 1 answered'),findsOneWidget);
    expect(session.answers,isEmpty);
    expect(session.history,isEmpty);
    expect(find.text('Explanation'),findsNothing);
    await tester.tap(find.text('Clear answer'));
    await tester.pump();
    expect(find.text('0 / 1 answered'),findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
