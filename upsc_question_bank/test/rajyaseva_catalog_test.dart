import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/models/combined_syllabus.dart';
import 'package:upsc_question_bank/models/question.dart';
import 'package:upsc_question_bank/models/rajyaseva_catalog.dart';

const pre = ExamOccurrence('pre','Rajyaseva Pre',2026,true);
const main1 = ExamOccurrence('main1','Rajyaseva Mains GS 1',2024,false);
const main2 = ExamOccurrence('main2','Rajyaseva Mains GS 2',2025,false);
const combined = ExamOccurrence('combined','Combined Prelims',2026,false);
const ambiguous = ExamOccurrence('unknown','GS 1',2024,false);
Question q(String id, String subject, String sid, String topic, String tid, List<ExamOccurrence> exams,
  {bool premium=false, bool written=false}) => Question(
    id,subject,2026,'Prompt $id',written?const []:const ['A','B'],
    written?const []:const ['a','b'],premium,'easy',topic,exams,sid,tid);
final subjects = <Map<String,dynamic>>[
  {'id':'s1','name':'Indian Polity','slug':'polity'},
  {'id':'s2','name':'History','slug':'history'},
  {'id':'s3','name':'General Science','slug':'science'},
  {'id':'s4','name':'Environment','slug':'environment'},
];
final topics = <Map<String,dynamic>>[
  {'id':'t1','name':'Preamble','subject_id':'s1'},
  {'id':'t2','name':'Reformers','subject_id':'s2'},
  {'id':'t3','name':'Health','subject_id':'s3'},
  {'id':'t4','name':'Ecology','subject_id':'s4'},
];
final questions = [
  q('pre','Indian Polity','s1','Preamble','t1',[pre]),
  q('combined','Indian Polity','s1','Preamble','t1',[combined]),
  q('both','Indian Polity','s1','Preamble','t1',[pre,main1,main1]),
  q('history','History','s2','Reformers','t2',[pre]),
  q('health','General Science','s3','Health','t3',[pre]),
  q('main','Indian Polity','s1','Preamble','t1',[main2]),
  q('written','History','s2','Reformers','t2',[main1],written:true),
  q('locked','Environment','s4','Ecology','t4',[pre,main1],premium:true),
  q('unknown','Indian Polity','s1','Preamble','t1',[ambiguous]),
];
RajyasevaCatalog catalog(bool premium) => RajyasevaCatalog(
  questions:questions,subjects:subjects,topics:topics,
  examCatalog:[{'examinations':{'id':'empty','name':'Rajyaseva Mains GS 3','exam_year':2024,'is_demo':false}}],
  topicRoutes:const {'t2':CombinedRoute('history','reformers'),'t3':CombinedRoute('science','health')},
  premium:premium,
);
Set<String> ids(List<Question> items) => items.map((q)=>q.id).toSet();
void main() {
  test('explicit family and stage names, never classify bare or mixed exams', () {
    expect(rajyasevaStage('Rajyaseva Pre'),RajyasevaStage.prelims);
    expect(rajyasevaStage('MPSC Rajyaseva Mains (GS 2)'),RajyasevaStage.mains);
    expect(rajyasevaStage('राज्यसेवा पूर्व परीक्षा'),RajyasevaStage.prelims);
    expect(rajyasevaStage('State Services Main'),RajyasevaStage.mains);
    expect(rajyasevaStage('GS 1'),isNull);
    expect(rajyasevaStage('Combined Prelims'),isNull);
    expect(rajyasevaStage('Rajyaseva Pre and Mains'),isNull);
    expect(rajyasevaStage('Not Rajyaseva Pre'),isNull);
  });
  test('eight subjects and exactly three named science branches', () {
    expect(rajyasevaSubjects.length,8);
    expect(rajyasevaScience.branches.length,3);
    expect(history.branches.length,3);
    expect(geography.branches.length,3);
  });
  test('prelims exact occurrence filter, theme routing, demo labels and premium', () {
    final c=catalog(false);
    expect(ids(c.items(polity)),{'pre','both'});
    expect(ids(c.items(history,'reformers')),{'history'});
    expect(ids(c.items(rajyasevaScience,'unassigned')),{'health'});
    expect(c.items(environment),isEmpty);
    expect(ids(catalog(true).items(environment)),{'locked'});
    expect(c.sourceLabel(questions.first,RajyasevaStage.prelims),contains('Demo (not PYQ)'));
    expect(c.sourceLabel(questions[2],RajyasevaStage.prelims),isNot(contains('Mains')));
    expect(c.topicList(polity).single.questions.length,2);
  });
  test('mains distinct exam IDs, years, written prompts and empty catalogue papers', () {
    final c=catalog(false);
    expect(c.mainsYears.first,2025);
    expect(c.mainsYears.last,2012);
    expect(c.mainsYears,contains(2017));
    expect(c.mainsYears,isNot(contains(2027)));
    final papers=c.mainsPapers(2024);
    expect(papers.length,2);
    final gs=papers.singleWhere((p)=>p.exam.id=='main1');
    expect(ids(gs.objective),{'both'});
    expect(ids(gs.written),{'written'});
    expect(gs.locked,1);
    expect(papers.singleWhere((p)=>p.exam.id=='empty').objective,isEmpty);
    expect(c.mainsPapers(2025).single.objective.single.id,'main');
    expect(c.mainsPapers(2023),isEmpty);
  });
}
