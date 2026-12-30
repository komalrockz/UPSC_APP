import '../core/utils/natural_sort.dart';
import 'combined_syllabus.dart';
import 'question.dart';

enum RajyasevaStage { prelims, mains }

const rajyasevaScience = CombinedSubject('science', 'General Science · सामान्य विज्ञान', [
  CombinedBranch('biology', 'Biology · जीवशास्त्र'),
  CombinedBranch('chemistry', 'Chemistry · रसायनशास्त्र'),
  CombinedBranch('physics', 'Physics · भौतिकशास्त्र'),
]);

const rajyasevaSubjects = <CombinedSubject>[
  history, geography, polity, panchayat, economy, rajyasevaScience, environment, currentAffairs,
];

/// The existing examination catalogue has no family/stage columns.
/// Recognize only explicit Rajyaseva/State Services + stage prefixes.
/// Bare GS paper names and ambiguous mixed-stage labels are not inferred.
RajyasevaStage? rajyasevaStage(String raw) {
  final name = raw.trim().toLowerCase()
      .replaceAll(RegExp(r'[\s_–—:()/.,-]+'), ' ').trim();
  final family = RegExp(
    r'^(?:mpsc )?(?:rajyaseva|rajyasewa|rajya seva|rajya sewa|state services?|राज्यसेवा|राज्य सेवा)(?: exam(?:ination)?)? ',
    unicode: true,
  );
  final match = family.firstMatch(name);
  if (match == null) return null;
  final tail = name.substring(match.end);
  final pre = RegExp(r'^(?:pre|prelim|prelims|preliminary|पूर्व)(?: |$)').hasMatch(tail);
  final main = RegExp(r'^(?:main|mains|मुख्य)(?: |$)').hasMatch(tail);
  if (RegExp(r'(?:^| )(?:combined|combine|group b|group c)(?: |$)').hasMatch(tail)) return null;
  final anyPre = RegExp(r'(?:^| )(?:pre|prelim|prelims|preliminary|पूर्व)(?: |$)').hasMatch(tail);
  final anyMain = RegExp(r'(?:^| )(?:main|mains|मुख्य)(?: |$)').hasMatch(tail);
  if (anyPre && anyMain) return null;
  return pre ? RajyasevaStage.prelims : main ? RajyasevaStage.mains : null;
}

bool validRajyasevaMcq(Question q) => q.options.length >= 2 &&
    q.options.length == q.optionIds.length && q.optionIds.toSet().length == q.optionIds.length;

class RajyasevaPaper {
  final ExamOccurrence exam;
  final List<Question> objective, written;
  final int locked, invalid;
  RajyasevaPaper(this.exam, this.objective, this.written, this.locked, this.invalid);
  String get subtitle => [
    '${objective.length} MCQs',
    if (written.isNotEmpty) '${written.length} prompts without options',
    if (locked > 0) '$locked premium locked',
    if (invalid > 0) '$invalid incomplete',
    if (exam.demo) 'Demo (not PYQ)',
  ].join(' · ');
}

class RajyasevaCatalog {
  final List<Question> questions;
  final List<Map<String, dynamic>> subjects, topics, examCatalog;
  final Map<String, CombinedRoute> topicRoutes;
  final bool premium;
  late final CombinedCatalog _router = CombinedCatalog(
    questions: const [],
    subjects: subjects,
    topics: topics,
    examStreams: const {},
    demoStreams: const {},
    topicRoutes: topicRoutes,
  );

  RajyasevaCatalog({
    required this.questions,
    required this.subjects,
    required this.topics,
    required this.examCatalog,
    required this.topicRoutes,
    required this.premium,
  });

  bool accessible(Question q) => premium || !q.premium;

  List<ExamOccurrence> occurrences(Question q, RajyasevaStage stage) =>
      q.examinations.where((e) => rajyasevaStage(e.name) == stage).toList();

  String sourceLabel(Question q, RajyasevaStage stage, {String? examId}) {
    final result = occurrences(q, stage).where((e) => examId == null || e.id == examId)
      .map((e) => '${e.name} · ${e.year}${e.demo ? ' · Demo (not PYQ)' : ''}')
      .toSet().toList()..sort(naturalCompare);
    return result.join(' / ');
  }

  bool _routeMatches(Question q, CombinedSubject subject, String? branch) =>
      _router.matchesRoute(_router.route(q.subjectId, q.topicId, q.subject), subject, branch);

  List<Question> get prelimsQuestions => questions.where((q) =>
      accessible(q) && validRajyasevaMcq(q) && occurrences(q, RajyasevaStage.prelims).isNotEmpty).toList();

  List<Question> items(CombinedSubject subject, [String? branch]) =>
      prelimsQuestions.where((q) => _routeMatches(q, subject, branch)).toList();

  int get unplaced => prelimsQuestions.where(
    (q) => !rajyasevaSubjects.any((s) => _routeMatches(q, s, null)),
  ).length;

  List<CombinedTopic> topicList(CombinedSubject subject, [String? branch]) {
    final labels = <String, String>{};
    final groups = <String, List<Question>>{};
    for (final t in topics) {
      final id = t['id'] as String;
      if (!_router.matchesRoute(_router.route(t['subject_id'] as String?, id), subject, branch)) continue;
      labels[id] = t['name'] as String;
      groups[id] = [];
    }
    for (final q in items(subject, branch)) {
      final key = q.topicId ?? (q.topic.isEmpty ? '' : 'name:${q.subject}:${q.topic}');
      labels.putIfAbsent(key, () => q.topic.isEmpty ? 'Uncategorized questions' : q.topic);
      (groups[key] ??= []).add(q);
    }
    return labels.entries.map((e) => CombinedTopic(e.key, e.value, groups[e.key]!)).toList()
      ..sort((a, b) {
        if (a.key.isEmpty) return b.key.isEmpty ? 0 : 1;
        if (b.key.isEmpty) return -1;
        final order = naturalCompare(a.label, b.label);
        return order == 0 ? a.key.compareTo(b.key) : order;
      });
  }

  Map<String, ExamOccurrence> _mainsExams() {
    final exams = <String, ExamOccurrence>{};
    for (final row in examCatalog) {
      final raw = row['examinations'];
      if (raw is! Map) continue;
      final e = ExamOccurrence.fromJson(Map<String, dynamic>.from(raw));
      if (rajyasevaStage(e.name) == RajyasevaStage.mains) exams[e.id] = e;
    }
    for (final q in questions) {
      for (final e in occurrences(q, RajyasevaStage.mains)) {
        exams[e.id] = e;
      }
    }
    return exams;
  }

  /// PDF years 2012–2024; include actual additional years as content is added.
  List<int> get mainsYears => ({
    for (var y = 2012; y <= 2024; y++) y,
    ..._mainsExams().values.map((e) => e.year),
  }.toList()..sort((a, b) => b.compareTo(a)));

  List<RajyasevaPaper> mainsPapers(int year) {
    final exams = _mainsExams().values.where((e) => e.year == year).toList();
    final result = <RajyasevaPaper>[];
    for (final exam in exams) {
      final objective = <Question>[], written = <Question>[];
      var locked = 0, invalid = 0;
      final seen = <String>{};
      for (final q in questions) {
        if (!q.examinations.any((e) => e.id == exam.id && rajyasevaStage(e.name) == RajyasevaStage.mains) || !seen.add(q.id)) continue;
        if (!accessible(q)) {
          locked++;
        } else if (validRajyasevaMcq(q)) {
          objective.add(q);
        } else if (q.options.isEmpty && q.optionIds.isEmpty) {
          written.add(q);
        } else {
          invalid++;
        }
      }
      objective.sort((a,b) => a.id.compareTo(b.id));
      written.sort((a,b) => a.id.compareTo(b.id));
      result.add(RajyasevaPaper(exam, objective, written, locked, invalid));
    }
    result.sort((a,b) {
      final byName = naturalCompare(a.exam.name,b.exam.name);
      if (byName != 0) return byName;
      if (a.exam.demo != b.exam.demo) return a.exam.demo ? 1 : -1;
      return a.exam.id.compareTo(b.exam.id);
    });
    return result;
  }
}
