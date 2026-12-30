import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/models/combined_syllabus.dart';
import 'package:upsc_question_bank/models/question.dart';

const preExam = ExamOccurrence('pre', 'Combined Prelims', 2026, false);
const mains1Exam = ExamOccurrence('p1', 'Combined Mains Paper 1', 2025, false);
const mains2Exam = ExamOccurrence('p2', 'Combined Mains Paper 2', 2025, false);
const rajExam = ExamOccurrence('raj', 'Rajyaseva Pre', 2025, false);
const demoExam = ExamOccurrence('demo', 'Combine Pre', 2026, true);

Question q(String id, String subject, String sid, String topic, String? tid,
    List<ExamOccurrence> exams) => Question(
      id, subject, 2025, 'Question $id', const ['A', 'B'], const ['a', 'b'],
      false, 'easy', topic, exams, sid, tid,
    );

final subjects = <Map<String, dynamic>>[
  {'id':'s1','name':'Indian Polity','slug':'polity'},
  {'id':'s2','name':'History','slug':'history'},
  {'id':'s3','name':'English Grammar','slug':'english-grammar'},
  {'id':'s4','name':'Math','slug':'math'},
  {'id':'s5','name':'Reasoning','slug':'reasoning'},
  {'id':'s6','name':'Laws','slug':'laws'},
];
final topics = <Map<String, dynamic>>[
  {'id':'t1','name':'Preamble','subject_id':'s1'},
  {'id':'t2','name':'Reformers','subject_id':'s2'},
  {'id':'t3','name':'Noun','subject_id':'s3'},
  {'id':'t4','name':'Percentages','subject_id':'s4'},
  {'id':'t5','name':'Coding','subject_id':'s5'},
  {'id':'t6','name':'RTI','subject_id':'s6'},
  {'id':'t7','name':'Unsorted history','subject_id':'s2'},
  {'id':'t8','name':'Empty topic','subject_id':'s1'},
  {'id':'t9','name':'Other laws','subject_id':'s6'},
];
final questions = [
  q('pre-only','Indian Polity','s1','Preamble','t1',[preExam]),
  q('mains-only','Indian Polity','s1','Preamble','t1',[mains2Exam]),
  q('both','Indian Polity','s1','Preamble','t1',[preExam,mains2Exam,preExam]),
  q('raj-only','Indian Polity','s1','Preamble','t1',[rajExam]),
  q('unmapped','Indian Polity','s1','Preamble','t1',[]),
  q('paper1','English Grammar','s3','Noun','t3',[mains1Exam]),
  q('history','History','s2','Reformers','t2',[preExam]),
  q('math','Math','s4','Percentages','t4',[preExam,mains2Exam]),
  q('reason','Reasoning','s5','Coding','t5',[mains2Exam]),
  q('rti','Laws','s6','RTI','t6',[mains2Exam]),
  q('unclassified','History','s2','Unsorted history','t7',[preExam]),
  q('demo','Indian Polity','s1','Preamble','t1',[demoExam]),
  q('demo-direct','Indian Polity','s1','Preamble','t1',[]),
  q('missing-topic','Indian Polity','s1','',null,[preExam]),
  q('unknown-subject','Laws','s6','Other laws','t9',[mains2Exam]),
];
final catalogue = CombinedCatalog(
  questions: questions,
  subjects: subjects,
  topics: topics,
  examStreams: const {
    'pre':'prelims',
    'p1':'mains_paper1',
    'p2':'mains_paper2',
    'demo':'prelims',
  },
  demoStreams: const {'demo-direct': {'mains_paper2'}},
  topicRoutes: const {
    't2': CombinedRoute('history','reformers'),
    't6': CombinedRoute('rti_rts','rti'),
  },
);

Set<String> ids(List<Question> items) => items.map((q) => q.id).toSet();

void main() {
  test('PDF subject counts and paper separation', () {
    expect(combinedSubjects(CombinedStream.prelims).length,8);
    expect(combinedSubjects(CombinedStream.paper1),[marathi,english]);
    expect(combinedSubjects(CombinedStream.paper2).length,9);
    expect(history.branches.length,3);
    expect(geography.branches.length,3);
    expect(science.branches.length,5);
    expect(mathReasoning.branches.length,2);
    expect(rtiRts.branches.length,2);
  });
  test('explicit exam IDs isolate prelims and mains, no duplicates', () {
    final pre = catalogue.items(CombinedStream.prelims,polity);
    expect(ids(pre),{'pre-only','both','demo','missing-topic'});
    expect(pre.length,4);
    expect(ids(catalogue.items(CombinedStream.paper2,polity)),
        {'mains-only','both','demo-direct'});
    expect(catalogue.items(CombinedStream.paper1,polity),isEmpty);
  });
  test('topic route override is ID-based; no guesses for unknown history', () {
    expect(ids(catalogue.items(CombinedStream.prelims,history,'reformers')),{'history'});
    expect(ids(catalogue.items(CombinedStream.prelims,history,'unassigned')),{'unclassified'});
    expect(catalogue.items(CombinedStream.prelims,history,'india'),isEmpty);
    expect(ids(catalogue.items(CombinedStream.paper2,rtiRts,'rti')),{'rti'});
    expect(ids(catalogue.unplacedItems(CombinedStream.paper2)),{'unknown-subject'});
  });
  test('math and reasoning remain separate under one subject', () {
    expect(ids(catalogue.items(CombinedStream.paper2,mathReasoning,'math')),{'math'});
    expect(ids(catalogue.items(CombinedStream.paper2,mathReasoning,'reasoning')),{'reason'});
    expect(catalogue.items(CombinedStream.prelims,mathReasoning,'reasoning'),isEmpty);
  });
  test('paper 1 only exposes its mapped language exams', () {
    expect(ids(catalogue.items(CombinedStream.paper1,english)),{'paper1'});
    expect(catalogue.items(CombinedStream.paper2,english),isEmpty);
    expect(catalogue.items(CombinedStream.prelims,english),isEmpty);
  });
  test('active empty topics and uncategorized questions are discoverable', () {
    final rows = catalogue.topicList(CombinedStream.prelims,polity);
    expect(rows.singleWhere((t)=>t.key=='t8').questions,isEmpty);
    expect(ids(rows.singleWhere((t)=>t.key=='t1').questions),{'pre-only','both','demo'});
    expect(ids(rows.last.questions),{'missing-topic'});
  });
  test('demo sources are explicitly identified, only selected stage shown', () {
    final demo = questions.singleWhere((q)=>q.id=='demo');
    final direct = questions.singleWhere((q)=>q.id=='demo-direct');
    final both = questions.singleWhere((q)=>q.id=='both');
    expect(catalogue.sourceLabel(demo,CombinedStream.prelims),contains('Demo (not PYQ)'));
    expect(catalogue.sourceLabel(direct,CombinedStream.paper2),'Demo practice (not PYQ)');
    expect(catalogue.sourceLabel(both,CombinedStream.prelims),'Combined Prelims · 2026');
    expect(catalogue.eligible(direct,CombinedStream.prelims),isFalse);
  });
  test('legacy constructor and JSON without subject/topic IDs remain supported', () {
    final parsed = Question.fromJson({
      'id':'legacy','question_text':'Prompt','exam_year':null,
      'difficulty':'easy','is_premium':false,'subjects':{'name':'History'},'topics':null,
      'question_options':[
        {'id':'b','option_text':'B','option_order':2},
        {'id':'a','option_text':'A','option_order':1}
      ],
    });
    expect(parsed.subjectId,isNull);
    expect(parsed.topicId,isNull);
    expect(parsed.options,['A','B']);
    expect(parsed.examinations,isEmpty);
  });
}
