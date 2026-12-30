import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/models/question.dart';
import 'package:upsc_question_bank/models/question_paper.dart';
import 'package:upsc_question_bank/models/session.dart';

const e1 = ExamOccurrence('e1', 'Combined Pre', 2026, true);
const e2 = ExamOccurrence('e2', 'Rajyaseva Pre', 2026, false);
const e3 = ExamOccurrence('e3', 'Combined Pre', 2025, false);
Question q(String id, List<ExamOccurrence> exams, {bool premium = false, bool invalid = false}) =>
    Question(id, 'History', 2024, 'Prompt $id', invalid ? const ['A'] : const ['A','B'],
      invalid ? const ['a'] : const ['a','b'], premium, 'easy', 'Topic', exams);
final questions = [
  q('b',[e1,e1,e2]),
  q('a',[e1]),
  q('old',[e3]),
  q('locked',[e1],premium:true),
  q('bad',[e1],invalid:true),
  q('unmapped',[]),
];
final catalogue = <Map<String,dynamic>>[
  {'examinations':{'id':'empty','name':'Empty paper','exam_year':2026,'is_demo':false}},
];
List<QuestionPaper> papers(int year, bool premium) => papersForYear(
  year:year,questions:questions,examCatalog:catalogue,premium:premium,
);
QuestionPaper get paper => papers(2026,false).singleWhere((p)=>p.exam.id=='e1');

void main() {
  test('20 inclusive years descending from 2026 to 2007', () {
    expect(paperYears.length,20);
    expect(paperYears.first,2026);
    expect(paperYears.last,2007);
  });
  test('examination ID grouping, no duplicate, real access and empty catalog entries', () {
    expect(papers(2026,false).length,3);
    expect(paper.questions.map((q)=>q.id),['a','b']);
    expect(paper.lockedCount,1);
    expect(paper.invalidCount,1);
    expect(papers(2026,true).singleWhere((p)=>p.exam.id=='e1').questions.length,3);
    expect(papers(2026,false).singleWhere((p)=>p.exam.id=='empty').questions,isEmpty);
    expect(papers(2025,false).single.questions.single.id,'old');
  });
  test('selection changes, flags, cleared answers and frozen deadline', () {
    final now = DateTime(2026,12,19);
    final run = PaperRun(paper,startedAt:now,duration:const Duration(seconds:60));
    final a=paper.questions.first;
    expect(run.choose(a,0,now),isTrue);
    expect(run.choose(a,1,now),isTrue);
    expect(run.selection(a),1);
    expect(run.toggleMark(a,now),isTrue);
    expect(run.marked(a),isTrue);
    expect(run.choose(a,null,now),isTrue);
    expect(run.answered,0);
    expect(run.choose(a,0,now),isTrue);
    expect(run.secondsLeft(now.add(const Duration(seconds:30))),30);
    final deadline=now.add(const Duration(seconds:60));
    expect(run.choose(a,1,deadline),isFalse);
    run.freeze(deadline.add(const Duration(seconds:5)));
    expect(run.elapsedSeconds,60);
    expect(run.secondsLeft(deadline),0);
    expect(run.choose(a,1,now),isFalse);
    expect(run.pending.length,1);
  });
  test('grading counts, no double grading and pending-only retry', () {
    final start=DateTime(2026,12,19);
    final run=PaperRun(paper,startedAt:start);
    final a=paper.questions[0], b=paper.questions[1];
    run.choose(a,0,start);
    run.choose(b,1,start);
    expect(()=>run.record(a,const AnswerResult(0,0,true,'X')),throwsStateError);
    run.freeze(start.add(const Duration(seconds:8)));
    run.record(a,const AnswerResult(0,0,true,'X'));
    expect(run.complete,isFalse);
    expect(run.pending.single.id,b.id);
    expect(()=>run.record(a,const AnswerResult(0,0,true,'X')),throwsStateError);
    run.record(b,const AnswerResult(1,0,false,'Y'));
    expect(run.complete,isTrue);
    expect(run.correct,1);
    expect(run.incorrect,1);
    expect(run.unattempted,0);
    expect(run.elapsedSeconds,8);
  });
  test('no answer and skipped answers are not graded', () {
    final start=DateTime(2026,12,19);
    final run=PaperRun(paper,startedAt:start);
    run.freeze(start);
    expect(run.complete,isTrue);
    expect(run.unattempted,2);
    expect(run.pending,isEmpty);
    expect(run.correct,0);
  });
}
