import 'question.dart';
import 'question_paper.dart';

class DailyTest {
  final String id, date, subjectId, subject, title;
  final int durationMinutes;
  final bool demo, premium, released;
  final String? pdfPath;
  const DailyTest({
    required this.id, required this.date, required this.subjectId,
    required this.subject, required this.title, required this.durationMinutes,
    required this.demo, required this.premium, required this.released,
    this.pdfPath,
  });

  factory DailyTest.fromJson(Map<String, dynamic> row) => DailyTest(
    id: row['id'] as String, date: row['test_date'] as String,
    subjectId: row['subject_id'] as String, subject: row['subject'] as String,
    title: row['title'] as String, durationMinutes: row['duration_minutes'] as int,
    demo: row['is_demo'] as bool, premium: row['is_premium'] as bool,
    released: row['released'] as bool, pdfPath: row['pdf_path'] as String?,
  );

  String get displayTitle => '$title · $date';
}

class DailyCatalog {
  final String today;
  final List<DailyTest> tests;
  DailyCatalog(this.today, List<DailyTest> tests) : tests = List.unmodifiable(tests);

  factory DailyCatalog.fromJson(Map<String, dynamic> row) => DailyCatalog(
    row['today_ist'] as String,
    (row['tests'] as List).map((e) =>
      DailyTest.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
  );
}

class DailyLink {
  final int position;
  final String questionId;
  const DailyLink(this.position, this.questionId);
  factory DailyLink.fromJson(Map<String, dynamic> row) =>
      DailyLink(row['position'] as int, row['question_id'] as String);
}

QuestionPaper buildDailyPaper(DailyTest test, List<DailyLink> links,
    List<Question> questions, {required bool premium}) {
  if (!test.released) throw StateError('This test has not been released.');
  if (test.premium && !premium) throw StateError('Premium subscription required.');
  if ((!test.demo && links.length != 25) || links.isEmpty || links.length > 25) {
    throw StateError('The complete question set is not available.');
  }
  final sorted = [...links]..sort((a, b) => a.position.compareTo(b.position));
  final byId = {for (final q in questions) q.id: q};
  final selected = <Question>[];
  final seen = <String>{};
  for (var i = 0; i < sorted.length; i++) {
    final link = sorted[i];
    final q = byId[link.questionId];
    if (link.position != i + 1 || !seen.add(link.questionId) || q == null ||
        q.subjectId != test.subjectId || (q.premium && (!premium || !test.premium)) ||
        q.options.length < 2 || q.options.length != q.optionIds.length ||
        q.optionIds.toSet().length != q.optionIds.length) {
      throw StateError('A scheduled question is unavailable or invalid.');
    }
    selected.add(q);
  }
  return QuestionPaper(
    ExamOccurrence('daily:${test.id}', test.title,
        int.parse(test.date.substring(0, 4)), test.demo),
    selected, 0, 0,
  );
}
