import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/models/question.dart';
import 'package:upsc_question_bank/models/session.dart';
import 'package:upsc_question_bank/screens/all_questions_screen.dart';
import 'package:upsc_question_bank/widgets/study_topic_list.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Topic progress remains usable at 320px, 1.5x text, $brightness',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var selected = false;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness, useMaterial3: true),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.5)),
          child: child!,
        ),
        home: Scaffold(body: ListView(padding: const EdgeInsets.all(16), children: [
          const StudyProgressOverview(attempted: 11, total: 52),
          const SizedBox(height: 16),
          StudyTopicGroup(rows: [
            StudyTopicRow(title: '01 प्रस्तावना', attempted: 2, total: 2,
              onTap: () => selected = true),
            StudyTopicRow(title: '03 भारताच्या घटनेची ठळक वैशिष्ट्ये',
              attempted: 1, total: 2, onTap: () {}),
            StudyTopicRow(title: '04 नागरिकत्व', attempted: 0, total: 0, onTap: () {}),
          ]),
        ])),
      ));
      expect(find.text('21%'), findsOneWidget);
      expect(find.text('01 प्रस्तावना'), findsOneWidget);
      expect(find.text('01'), findsNothing);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.byIcon(Icons.timelapse_rounded), findsOneWidget);
      await tester.ensureVisible(find.text('01 प्रस्तावना'));
      await tester.tap(find.text('01 प्रस्तावना'));
      expect(selected, isTrue);
      await tester.ensureVisible(find.text('04 नागरिकत्व'));
      expect(find.text('No questions yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Syllabus counts and exact admin title remain intact', (tester) async {
    const title = '01 प्रस्तावना';
    final session = PracticeSession('test')
      ..loading = false
      ..subjectCatalog = [{'id': 's', 'name': 'Indian Polity'}]
      ..topicCatalog = [{'id': 't', 'subject_id': 's', 'name': title}]
      ..questions = [
        const Question('q1', 'Indian Polity', null, 'Question 1',
          ['A', 'B'], ['a', 'b'], false, 'easy', title, [], 's', 't'),
        const Question('q2', 'Indian Polity', null, 'Question 2',
          ['A', 'B'], ['c', 'd'], false, 'easy', title, [], 's', 't'),
      ];
    session.history.addAll([
      {'question_id': 'q1'}, {'question_id': 'q1'},
    ]);
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home: SyllabusTopicScreen(
      session: session, subject: 'Indian Polity',
    )));
    final overview = tester.widget<StudyProgressOverview>(
      find.byType(StudyProgressOverview),
    );
    final row = tester.widget<StudyTopicRow>(find.byType(StudyTopicRow));
    expect(overview.total, 2);
    expect(overview.attempted, 1);
    expect(row.title, title);
    expect(row.total, 2);
    expect(row.attempted, 1);
    expect(find.text('01'), findsNothing);
    expect(find.byType(TextFormField), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
