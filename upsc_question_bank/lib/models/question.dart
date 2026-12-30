class ExamOccurrence {
  final String id, name;
  final int year;
  final bool demo;
  const ExamOccurrence(this.id, this.name, this.year, this.demo);
  factory ExamOccurrence.fromJson(Map<String, dynamic> row) => ExamOccurrence(
    row['id'] as String,
    row['name'] as String,
    row['exam_year'] as int,
    row['is_demo'] as bool,
  );
}

class Question {
  final String id, subject, prompt;
  final int? year;
  final List<String> options, optionIds;
  final bool premium;
  final String difficulty, topic;
  final List<ExamOccurrence> examinations;
  final String? subjectId, topicId;
  const Question(
    this.id,
    this.subject,
    this.year,
    this.prompt,
    this.options,
    this.optionIds,
    this.premium,
    this.difficulty,
    this.topic, [
    this.examinations = const [],
    this.subjectId,
    this.topicId,
  ]);
  factory Question.fromJson(Map<String, dynamic> row) {
    final options =
        List<Map<String, dynamic>>.from(row['question_options'] as List)..sort(
          (a, b) =>
              (a['option_order'] as int).compareTo(b['option_order'] as int),
        );
    return Question(
      row['id'] as String,
      (row['subjects'] as Map)['name'] as String,
      row['exam_year'] as int?,
      row['question_text'] as String,
      options.map((o) => o['option_text'] as String).toList(),
      options.map((o) => o['id'] as String).toList(),
      row['is_premium'] as bool,
      row['difficulty'] as String,
      (row['topics'] as Map?)?['name'] as String? ?? '',
      (row['question_exam_links'] as List? ?? const [])
          .map((link) => (link as Map)['examinations'])
          .whereType<Map>()
          .map(
            (exam) => ExamOccurrence.fromJson(Map<String, dynamic>.from(exam)),
          )
          .toList(),
      (row['subjects'] as Map)['id'] as String?,
      (row['topics'] as Map?)?['id'] as String?,
    );
  }
}
