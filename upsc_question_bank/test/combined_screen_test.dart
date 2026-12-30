import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/models/combined_syllabus.dart';
import 'package:upsc_question_bank/models/question.dart';
import 'package:upsc_question_bank/models/session.dart';
import 'package:upsc_question_bank/screens/combined_screen.dart';
import 'package:upsc_question_bank/screens/practice_screen.dart';
import 'package:upsc_question_bank/services/combined_service.dart';

PracticeSession fixtureSession() => PracticeSession('test-user')
  ..loading = false
  ..subjectCatalog = [
    {'id':'sEnglish','name':'English Grammar','slug':'english-grammar'},
    {'id':'sHistory','name':'History','slug':'history'},
    {'id':'sPolity','name':'Indian Polity','slug':'polity'},
  ]
  ..topicCatalog = [
    {'id':'tEnglish','name':'Noun','subject_id':'sEnglish'},
    {'id':'tHistory','name':'Social Reformers','subject_id':'sHistory'},
    {'id':'tPolity','name':'Preamble','subject_id':'sPolity'},
  ]
  ..questions = const [
    Question('qEnglish','English Grammar',null,'Choose the noun.',
      ['Courage','Swiftly'],['a','b'],false,'easy','Noun',[],
      'sEnglish','tEnglish'),
    Question('qHistory','History',null,'History fixture question.',
      ['A','B'],['a','b'],false,'easy','Social Reformers',[],
      'sHistory','tHistory'),
    Question('qPolity','Indian Polity',null,'Polity fixture question.',
      ['A','B'],['a','b'],false,'easy','Preamble',[],
      'sPolity','tPolity'),
  ];

const metadata = CombinedMetadata(
  {},
  {
    'qEnglish': {'mains_paper1'},
    'qHistory': {'prelims'},
    'qPolity': {'mains_paper2'},
  },
  {'tHistory': CombinedRoute('history','reformers')},
);

void main() {
  testWidgets('Combined Mains -> Paper 1 -> English -> Noun -> existing practice',
      (tester) async {
    final session = fixtureSession();
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home: CombinedScreen(
      session: session, mains: true, initialMetadata: metadata,
    )));
    expect(find.text('Paper 1'), findsOneWidget);
    expect(find.text('Paper 2'), findsOneWidget);
    await tester.tap(find.text('Paper 1'));
    await tester.pumpAndSettle();
    expect(find.text(marathi.label), findsOneWidget);
    expect(find.text(english.label), findsOneWidget);
    expect(find.text(polity.label), findsNothing);
    await tester.tap(find.text(english.label));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Noun'));
    await tester.pumpAndSettle();
    final practice = tester.widget<PracticeScreen>(find.byType(PracticeScreen));
    expect(practice.items.map((q) => q.id), ['qEnglish']);
    expect(practice.questionLabels['qEnglish'], 'Demo practice (not PYQ)');
  });

  testWidgets('Combined Prelims -> History -> Social Reformers -> filtered practice',
      (tester) async {
    final session = fixtureSession();
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home: CombinedScreen(
      session: session, mains: false, initialMetadata: metadata,
    )));
    expect(find.text('Paper 1'), findsNothing);
    await tester.tap(find.text(history.label));
    await tester.pumpAndSettle();
    expect(find.text(history.branches[0].label), findsOneWidget);
    expect(find.text(history.branches[1].label), findsOneWidget);
    await tester.tap(find.text(history.branches[2].label));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Social Reformers'));
    await tester.pumpAndSettle();
    final practice = tester.widget<PracticeScreen>(find.byType(PracticeScreen));
    expect(practice.items.map((q) => q.id), ['qHistory']);
  });

  testWidgets('Paper 2 empty syllabus topic is handled without opening practice',
      (tester) async {
    final session = fixtureSession();
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home: CombinedScreen(
      session: session, mains: true,
      stream: CombinedStream.paper2, subject: geography,
      branch: geography.branches[0], initialMetadata: metadata,
    )));
    expect(find.text('No topics configured yet.'), findsOneWidget);
    expect(find.byType(PracticeScreen), findsNothing);
  });
}
