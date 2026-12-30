import '../core/utils/natural_sort.dart';
import 'question.dart';
import 'session.dart' show AnswerResult;

const paperDuration = Duration(minutes: 60);
final paperYears = List<int>.unmodifiable(
  List.generate(20, (index) => 2026 - index),
);

class QuestionPaper {
  final ExamOccurrence exam;
  final List<Question> questions;
  final int lockedCount, invalidCount;
  QuestionPaper(this.exam, List<Question> questions, this.lockedCount, this.invalidCount)
      : questions = List.unmodifiable(questions);

  String get title => '${exam.name} · ${exam.year}';
  String get subtitle => [
    '${questions.length} available MCQs',
    if (exam.demo) 'Demo (not PYQ)',
    if (lockedCount > 0) '$lockedCount premium locked',
    if (invalidCount > 0) '$invalidCount unavailable',
  ].join(' · ');
}

/// Use actual occurrence IDs, not question.exam_year or guessed exam names.
/// The existing question bank does not contain original paper positions.
List<QuestionPaper> papersForYear({
  required int year,
  required List<Question> questions,
  required List<Map<String, dynamic>> examCatalog,
  required bool premium,
}) {
  final exams = <String, ExamOccurrence>{};
  for (final row in examCatalog) {
    final raw = row['examinations'];
    if (raw is! Map) continue;
    final e = ExamOccurrence.fromJson(Map<String, dynamic>.from(raw));
    if (e.year == year) exams[e.id] = e;
  }
  final grouped = <String, Map<String, Question>>{};
  for (final q in questions) {
    for (final e in q.examinations) {
      if (e.year != year) continue;
      exams[e.id] = e;
      (grouped[e.id] ??= {})[q.id] = q;
    }
  }
  final result = <QuestionPaper>[];
  for (final e in exams.values) {
    final available = <Question>[];
    var locked = 0, invalid = 0;
    for (final q in grouped[e.id]?.values ?? const <Question>[]) {
      if (q.premium && !premium) {
        locked++;
      } else if (q.options.length < 2 ||
          q.options.length != q.optionIds.length ||
          q.optionIds.toSet().length != q.optionIds.length) {
        invalid++;
      } else {
        available.add(q);
      }
    }
    available.sort((a, b) => a.id.compareTo(b.id));
    result.add(QuestionPaper(e, available, locked, invalid));
  }
  result.sort((a, b) {
    final order = naturalCompare(a.exam.name, b.exam.name);
    if (order != 0) return order;
    if (a.exam.demo != b.exam.demo) return a.exam.demo ? 1 : -1;
    return a.exam.id.compareTo(b.exam.id);
  });
  return result;
}

/// One local test. Answers are editable until the deadline or final submit.
/// Backend grading results are copied out of the shared practice cache.
class PaperRun {
  final QuestionPaper paper;
  final Duration duration;
  final DateTime startedAt;
  late final DateTime deadline = startedAt.add(duration);
  final _picks = <String, int>{};
  final _marked = <String>{};
  final _graded = <String, AnswerResult>{};
  DateTime? _endedAt;
  PaperRun(this.paper, {
    required this.startedAt,
    this.duration = paperDuration,
  });

  bool get frozen => _endedAt != null;
  bool expired(DateTime now) => !now.isBefore(deadline);
  int get answered => _picks.length;
  int get unattempted => paper.questions.length - answered;
  int get saved => _graded.length;
  int get correct => _graded.values.where((r) => r.isCorrect).length;
  int get incorrect => saved - correct;
  bool get complete => frozen && saved == answered;
  int? selection(Question q) => _picks[q.id];
  bool marked(Question q) => _marked.contains(q.id);
  AnswerResult? grade(Question q) => _graded[q.id];
  Iterable<Question> get pending => paper.questions.where(
    (q) => _picks.containsKey(q.id) && !_graded.containsKey(q.id),
  );

  int secondsLeft(DateTime now) {
    final ms = deadline.difference(_endedAt ?? now).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil().clamp(0, duration.inSeconds).toInt();
  }
  int get elapsedSeconds {
    final elapsed = (_endedAt ?? startedAt).difference(startedAt).inSeconds;
    return elapsed.clamp(0, duration.inSeconds).toInt();
  }

  bool choose(Question q, int? option, DateTime now) {
    if (frozen || expired(now) || !paper.questions.any((x) => x.id == q.id)) return false;
    if (option == null) {
      _picks.remove(q.id);
    } else {
      if (option < 0 || option >= q.options.length) return false;
      _picks[q.id] = option;
    }
    return true;
  }
  bool toggleMark(Question q, DateTime now) {
    if (frozen || expired(now) || !paper.questions.any((x) => x.id == q.id)) return false;
    if (!_marked.add(q.id)) _marked.remove(q.id);
    return true;
  }
  void freeze(DateTime now) {
    _endedAt ??= expired(now) ? deadline : now;
  }

  void record(Question q, AnswerResult result) {
    if (!frozen || !pending.any((x) => x.id == q.id) ||
        result.selected != _picks[q.id]) {
      throw StateError('Unexpected test grading result');
    }
    _graded[q.id] = result;
  }
}

String paperClock(int seconds) =>
    '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
