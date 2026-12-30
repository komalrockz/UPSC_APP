import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/models/combined_syllabus.dart';
import 'package:upsc_question_bank/models/question.dart';
import 'package:upsc_question_bank/models/session.dart';
import 'package:upsc_question_bank/screens/practice_screen.dart';
import 'package:upsc_question_bank/screens/rajyaseva_screen.dart';
import 'package:upsc_question_bank/services/combined_service.dart';

const pre=ExamOccurrence('pre','Rajyaseva Pre',2026,true);
const main1=ExamOccurrence('m','Rajyaseva Mains GS 1',2024,true);
const q=Question('q','Indian Polity',2026,'Prompt',['A','B'],['a','b'],false,'easy','Preamble',[pre,main1],'s','t');
const metadata=CombinedMetadata({}, {}, {});
PracticeSession fixture()=>PracticeSession('test')
  ..loading=false
  ..subjectCatalog=[{'id':'s','name':'Indian Polity','slug':'polity'}]
  ..topicCatalog=[{'id':'t','name':'Preamble','subject_id':'s'}]
  ..questions=[q];

void main() {
  testWidgets('Rajyaseva -> Prelims -> polity -> topic -> existing practice', (tester) async {
    final session=fixture();
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home:RajyasevaScreen(session:session,initialMetadata:metadata)));
    await tester.tap(find.text('Prelims · पूर्व परीक्षा'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(polity.label));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preamble'));
    await tester.pumpAndSettle();
    final practice=tester.widget<PracticeScreen>(find.byType(PracticeScreen));
    expect(practice.items.single.id,'q');
    expect(practice.questionLabels['q'],contains('Rajyaseva Pre'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Rajyaseva -> Mains -> year -> exact paper -> practice', (tester) async {
    final session=fixture();
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home:RajyasevaScreen(session:session,initialMetadata:metadata)));
    await tester.tap(find.text('Mains · मुख्य परीक्षा'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2024'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rajyaseva Mains GS 1'));
    await tester.pumpAndSettle();
    final practice=tester.widget<PracticeScreen>(find.byType(PracticeScreen));
    expect(practice.questionLabels['q'],contains('Rajyaseva Mains GS 1'));
    expect(practice.questionLabels['q'],isNot(contains('Rajyaseva Pre')));
    await tester.pumpWidget(const SizedBox());
  });
}
