import 'daily_test.dart';
import 'question.dart';
import 'question_paper.dart';
import 'session.dart';

/// Immutable personal review snapshot. Scores are copied from the existing
/// grading response; this is not a server-certified competitive exam score.
class DailyTestAttempt {
  final DailyTest test;
  final PaperRun run;
  final DateTime submittedAt;
  const DailyTestAttempt(this.test, this.run, this.submittedAt);

  static Map<String, dynamic> snapshot(DailyTest test, PaperRun run) {
    if (!run.complete) throw StateError('Test is not fully submitted.');
    return {
      'test': {
        'id': test.id, 'test_date': test.date, 'subject_id': test.subjectId,
        'subject': test.subject, 'title': test.title,
        'duration_minutes': test.durationMinutes, 'is_demo': test.demo,
        'is_premium': test.premium, 'released': true,
      },
      'elapsed_seconds': run.elapsedSeconds,
      'questions': [
        for (final q in run.paper.questions) {
          'id': q.id, 'prompt': q.prompt, 'options': q.options,
          'option_ids': q.optionIds, 'premium': q.premium,
          'difficulty': q.difficulty, 'topic': q.topic,
          if (run.grade(q) != null) 'answer': _encode(run.grade(q)!),
        },
      ],
    };
  }

  static Map<String, dynamic> _encode(AnswerResult r) => {
    'selected': r.selected, 'correct': r.correct,
    'is_correct': r.isCorrect, 'explanation': r.explanation,
  };

  factory DailyTestAttempt.fromRow(Map<String, dynamic> row) {
    final data = Map<String, dynamic>.from(row['snapshot'] as Map);
    final test = DailyTest.fromJson(Map<String, dynamic>.from(data['test'] as Map));
    final questions = <Question>[];
    final answers = <String, AnswerResult>{};
    for (final raw in data['questions'] as List) {
      final q = Map<String, dynamic>.from(raw as Map);
      final item = Question(q['id'] as String, test.subject, null, q['prompt'] as String,
        List<String>.from(q['options'] as List), List<String>.from(q['option_ids'] as List),
        q['premium'] as bool, q['difficulty'] as String, q['topic'] as String,
        const [], test.subjectId);
      final a = q['answer'];
      if (a is Map) {
        answers[item.id] = AnswerResult(a['selected'] as int, a['correct'] as int,
          a['is_correct'] as bool, a['explanation'] as String);
      }
      questions.add(item);
    }
    final duration = Duration(minutes: test.durationMinutes);
    final started = DateTime.parse(row['started_at'] as String);
    final elapsed = data['elapsed_seconds'] as int;
    if (elapsed < 0 || elapsed > duration.inSeconds) throw StateError('Invalid test duration');
    final paper = buildDailyPaper(test,
      [for (var i=0; i<questions.length; i++) DailyLink(i+1,questions[i].id)],
      questions, premium: true);
    final run = PaperRun(paper, startedAt: started, duration: duration);
    for (final q in questions) {
      final answer = answers[q.id];
      if (answer != null && !run.choose(q, answer.selected, started)) {
        throw StateError('Invalid saved answer');
      }
    }
    run.freeze(started.add(Duration(seconds: elapsed)));
    for (final q in questions) {
      final answer = answers[q.id];
      if (answer != null) run.record(q, answer);
    }
    return DailyTestAttempt(test, run, DateTime.parse(row['submitted_at'] as String));
  }
}
