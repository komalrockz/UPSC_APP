import 'package:flutter_test/flutter_test.dart';
import 'package:upsc_question_bank/models/daily_test.dart';
import 'package:upsc_question_bank/models/question.dart';

DailyTest testData({bool released = true, bool demo = false, bool premium = false}) =>
    DailyTest(id: 'test', date: '2026-12-19', subjectId: 's', subject: 'History',
      title: 'Daily Test', durationMinutes: 25, demo: demo, premium: premium,
      released: released);

Question q(int n, {String subject = 's', bool premium = false}) =>
    Question('q$n','History',null,'Question $n',['A','B'],['a','b'],
      premium,'easy','Topic',[],subject);

void main() {
  final questions = List.generate(25, (i) => q(i+1));
  final links = List.generate(25, (i) => DailyLink(i+1,'q${i+1}'));
  test('real test has exactly 25 questions in schedule order', () {
    final result = buildDailyPaper(testData(), links.reversed.toList(),
      questions.reversed.toList(), premium: false);
    expect(result.questions.map((q) => q.id), questions.map((q) => q.id));
  });
  test('future test and premium test without entitlement are rejected', () {
    expect(() => buildDailyPaper(testData(released: false),links,questions,premium: false), throwsStateError);
    expect(() => buildDailyPaper(testData(premium: true),links,questions,premium: false), throwsStateError);
  });
  test('incomplete set rejected; explicit demo may be shorter', () {
    expect(() => buildDailyPaper(testData(), links.take(3).toList(),questions,premium: false),throwsStateError);
    expect(buildDailyPaper(testData(demo:true), links.take(3).toList(),questions,premium:false).questions.length,3);
  });
  test('wrong subject and duplicate positions are rejected', () {
    expect(() => buildDailyPaper(testData(),links,[q(1,subject:'other'),...questions.skip(1)],premium:false),throwsStateError);
    expect(() => buildDailyPaper(testData(),[const DailyLink(2,'q1'),...links.skip(1)],questions,premium:false),throwsStateError);
  });
}
