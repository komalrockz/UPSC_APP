import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/models/daily_test.dart';
import 'package:upsc_question_bank/models/daily_test_attempt.dart';
import 'package:upsc_question_bank/models/question.dart';
import 'package:upsc_question_bank/models/question_paper.dart';
import 'package:upsc_question_bank/models/session.dart';

void main() {
  const testData = DailyTest(id: 'test', date: '2026-12-19',
    subjectId: 's', subject: 'History', title: 'Demo Test',
    durationMinutes: 25, demo: true, premium: false, released: true);
  const first = Question('q1','History',null,'First question',['A','B'],['a','b'],
    false,'easy','Topic',[], 's');
  const second = Question('q2','History',null,'Second question',['A','B'],['c','d'],
    false,'easy','Topic',[], 's');
  final start = DateTime.utc(2026,12,19,5);
  PaperRun createRun() => PaperRun(
    buildDailyPaper(testData,[const DailyLink(1,'q1'),const DailyLink(2,'q2')],
      [first,second],premium:false),
    startedAt:start,duration:const Duration(minutes:25));

  test('review snapshot preserves attempt, unanswered question and timing', () {
    final run = createRun();
    expect(run.choose(first,0,start),isTrue);
    run.freeze(start.add(const Duration(seconds:45)));
    run.record(first,const AnswerResult(0,1,false,'Review explanation'));
    final snapshot = DailyTestAttempt.snapshot(testData,run);
    final restored = DailyTestAttempt.fromRow({
      'started_at':start.toIso8601String(),
      'submitted_at':start.add(const Duration(seconds:46)).toIso8601String(),
      'snapshot':snapshot,
    });
    expect(restored.run.complete,isTrue);
    expect(restored.run.correct,0);
    expect(restored.run.incorrect,1);
    expect(restored.run.unattempted,1);
    expect(restored.run.elapsedSeconds,45);
    expect(restored.run.grade(restored.run.paper.questions.first)?.explanation,'Review explanation');
    expect(restored.run.paper.questions.last.prompt,'Second question');
  });
  test('unsubmitted test cannot be saved', () {
    expect(() => DailyTestAttempt.snapshot(testData,createRun()),throwsStateError);
  });
  test('all-unanswered submission remains a completed test', () {
    final run=createRun()..freeze(start.add(const Duration(seconds:10)));
    final restored=DailyTestAttempt.fromRow({
      'started_at':start.toIso8601String(),
      'submitted_at':start.add(const Duration(seconds:11)).toIso8601String(),
      'snapshot':DailyTestAttempt.snapshot(testData,run),
    });
    expect(restored.run.complete,isTrue);
    expect(restored.run.unattempted,2);
  });
}
