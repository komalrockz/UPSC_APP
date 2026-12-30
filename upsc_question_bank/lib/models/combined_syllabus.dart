import '../core/utils/natural_sort.dart';
import 'question.dart';

enum CombinedStream {
  prelims('prelims', 'Combined Prelims'),
  paper1('mains_paper1', 'Mains · Paper 1'),
  paper2('mains_paper2', 'Mains · Paper 2');

  final String key, label;
  const CombinedStream(this.key, this.label);
}

class CombinedBranch {
  final String key, label;
  const CombinedBranch(this.key, this.label);
}

class CombinedSubject {
  final String key, label;
  final List<CombinedBranch> branches;
  const CombinedSubject(this.key, this.label, [this.branches = const []]);
}

const polity = CombinedSubject('polity', 'Indian Polity · राज्यव्यवस्था');
const panchayat = CombinedSubject('panchayat', 'Panchayat Raj · पंचायतराज');
const history = CombinedSubject('history', 'History · इतिहास', [
  CombinedBranch('india', 'Indian History · भारताचा इतिहास'),
  CombinedBranch('maharashtra', 'Maharashtra History · महाराष्ट्राचा इतिहास'),
  CombinedBranch('reformers', 'Social Reformers · समाजसुधारक'),
]);
const geography = CombinedSubject('geography', 'Geography · भूगोल', [
  CombinedBranch('world', 'World Geography · जगाचा भूगोल'),
  CombinedBranch('india', 'Indian Geography · भारताचा भूगोल'),
  CombinedBranch('maharashtra', 'Maharashtra Geography · महाराष्ट्राचा भूगोल'),
]);
const economy = CombinedSubject('economy', 'Economy · अर्थव्यवस्था');
const science = CombinedSubject('science', 'General Science · सामान्य विज्ञान', [
  CombinedBranch('biology', 'Biology · जीवशास्त्र'),
  CombinedBranch('chemistry', 'Chemistry · रसायनशास्त्र'),
  CombinedBranch('physics', 'Physics · भौतिकशास्त्र'),
  CombinedBranch('health', 'Health & Nutrition · आरोग्य व पोषण'),
  CombinedBranch('technology', 'Science & Technology · विज्ञान व तंत्रज्ञान'),
]);
const mathReasoning = CombinedSubject('math_reasoning', 'Math & Reasoning', [
  CombinedBranch('math', 'Math · गणित'),
  CombinedBranch('reasoning', 'Reasoning · बुद्धिमत्ता'),
]);
const currentAffairs = CombinedSubject('current_affairs', 'Current Affairs · चालू घडामोडी');
const environment = CombinedSubject('environment', 'Environment · पर्यावरण');
const rtiRts = CombinedSubject('rti_rts', 'RTI & RTS Act', [
  CombinedBranch('rti', 'Right to Information (RTI)'),
  CombinedBranch('rts', 'Right to Services (RTS)'),
]);
const marathi = CombinedSubject('marathi', 'Marathi Grammar · मराठी व्याकरण');
const english = CombinedSubject('english', 'English Grammar');

const unassignedBranch = CombinedBranch('unassigned', 'Unassigned topics');
const uncategorizedTopic = '';

List<CombinedSubject> combinedSubjects(CombinedStream stream) => switch (stream) {
  CombinedStream.prelims => const [
    polity, panchayat, history, geography, economy, science, mathReasoning,
    currentAffairs,
  ],
  CombinedStream.paper1 => const [marathi, english],
  CombinedStream.paper2 => const [
    polity, panchayat, history, geography, environment, economy, science,
    rtiRts, mathReasoning,
  ],
};

class CombinedRoute {
  final String subject;
  final String? branch;
  const CombinedRoute(this.subject, [this.branch]);
}

String _key(String value) => value.trim().toLowerCase()
    .replaceAll(RegExp(r'[\s_–—-]+'), ' ');

/// Whole-name/slug aliases only. Never classify exam stages from text
/// or guess the branch of a generic topic from a partial keyword.
const _aliases = <String, CombinedRoute>{
  'polity': CombinedRoute('polity'),
  'indian polity': CombinedRoute('polity'),
  'indian politics': CombinedRoute('polity'),
  'constitution': CombinedRoute('polity'),
  'indian constitution': CombinedRoute('polity'),
  'राज्यव्यवस्था': CombinedRoute('polity'),
  'राज्यघटना': CombinedRoute('polity'),
  'पंचायतराज': CombinedRoute('panchayat'),
  'पंचायत राज': CombinedRoute('panchayat'),
  'panchayat raj': CombinedRoute('panchayat'),
  'panchayatraj': CombinedRoute('panchayat'),
  'panchayati raj': CombinedRoute('panchayat'),
  'panchayat': CombinedRoute('panchayat'),
  'history': CombinedRoute('history'),
  'इतिहास': CombinedRoute('history'),
  'indian history': CombinedRoute('history', 'india'),
  'history of india': CombinedRoute('history', 'india'),
  'भारताचा इतिहास': CombinedRoute('history', 'india'),
  'maharashtra history': CombinedRoute('history', 'maharashtra'),
  'history of maharashtra': CombinedRoute('history', 'maharashtra'),
  'महाराष्ट्राचा इतिहास': CombinedRoute('history', 'maharashtra'),
  'social reformers': CombinedRoute('history', 'reformers'),
  'समाजसुधारक': CombinedRoute('history', 'reformers'),
  'geography': CombinedRoute('geography'),
  'भूगोल': CombinedRoute('geography'),
  'world geography': CombinedRoute('geography', 'world'),
  'जगाचा भूगोल': CombinedRoute('geography', 'world'),
  'indian geography': CombinedRoute('geography', 'india'),
  'भारताचा भूगोल': CombinedRoute('geography', 'india'),
  'maharashtra geography': CombinedRoute('geography', 'maharashtra'),
  'महाराष्ट्राचा भूगोल': CombinedRoute('geography', 'maharashtra'),
  'economy': CombinedRoute('economy'),
  'economics': CombinedRoute('economy'),
  'indian economy': CombinedRoute('economy'),
  'अर्थव्यवस्था': CombinedRoute('economy'),
  'science': CombinedRoute('science'),
  'general science': CombinedRoute('science'),
  'सामान्य विज्ञान': CombinedRoute('science'),
  'biology': CombinedRoute('science', 'biology'),
  'जीवशास्त्र': CombinedRoute('science', 'biology'),
  'chemistry': CombinedRoute('science', 'chemistry'),
  'रसायनशास्त्र': CombinedRoute('science', 'chemistry'),
  'physics': CombinedRoute('science', 'physics'),
  'भौतिकशास्त्र': CombinedRoute('science', 'physics'),
  'health & nutrition': CombinedRoute('science', 'health'),
  'health and nutrition': CombinedRoute('science', 'health'),
  'science & technology': CombinedRoute('science', 'technology'),
  'science and technology': CombinedRoute('science', 'technology'),
  'math': CombinedRoute('math_reasoning', 'math'),
  'maths': CombinedRoute('math_reasoning', 'math'),
  'mathematics': CombinedRoute('math_reasoning', 'math'),
  'quantitative aptitude': CombinedRoute('math_reasoning', 'math'),
  'गणित': CombinedRoute('math_reasoning', 'math'),
  'reasoning': CombinedRoute('math_reasoning', 'reasoning'),
  'logical reasoning': CombinedRoute('math_reasoning', 'reasoning'),
  'बुद्धिमत्ता': CombinedRoute('math_reasoning', 'reasoning'),
  'math & reasoning': CombinedRoute('math_reasoning'),
  'math and reasoning': CombinedRoute('math_reasoning'),
  'maths and reasoning': CombinedRoute('math_reasoning'),
  'math reasoning': CombinedRoute('math_reasoning'),
  'current affairs': CombinedRoute('current_affairs'),
  'चालू घडामोडी': CombinedRoute('current_affairs'),
  'environment': CombinedRoute('environment'),
  'environment and ecology': CombinedRoute('environment'),
  'environment & ecology': CombinedRoute('environment'),
  'पर्यावरण': CombinedRoute('environment'),
  'rti & rts act': CombinedRoute('rti_rts'),
  'rti and rts act': CombinedRoute('rti_rts'),
  'rti rts': CombinedRoute('rti_rts'),
  'rti': CombinedRoute('rti_rts', 'rti'),
  'rti act': CombinedRoute('rti_rts', 'rti'),
  'right to information': CombinedRoute('rti_rts', 'rti'),
  'rts': CombinedRoute('rti_rts', 'rts'),
  'rts act': CombinedRoute('rti_rts', 'rts'),
  'right to services': CombinedRoute('rti_rts', 'rts'),
  'marathi': CombinedRoute('marathi'),
  'marathi grammar': CombinedRoute('marathi'),
  'मराठी': CombinedRoute('marathi'),
  'मराठी व्याकरण': CombinedRoute('marathi'),
  'english': CombinedRoute('english'),
  'english grammar': CombinedRoute('english'),
};

class CombinedTopic {
  final String key, label;
  final List<Question> questions;
  CombinedTopic(this.key, this.label, this.questions);
}

/// Pure data layer: explicit exam membership; topic overrides by stable ID.
class CombinedCatalog {
  final List<Question> questions;
  final List<Map<String, dynamic>> subjects, topics;
  final Map<String, String> examStreams;
  final Map<String, Set<String>> demoStreams;
  final Map<String, CombinedRoute> topicRoutes;
  CombinedCatalog({
    required this.questions,
    required this.subjects,
    required this.topics,
    required this.examStreams,
    required this.demoStreams,
    required this.topicRoutes,
  });

  CombinedRoute? route(String? subjectId, String? topicId, [String name = '']) {
    final override = topicRoutes[topicId];
    if (override != null) return override;
    for (final s in subjects) {
      if (subjectId != null && s['id'] == subjectId) {
        final slugRoute = _aliases[_key(s['slug'] as String? ?? '')];
        final nameRoute = _aliases[_key(s['name'] as String)];
        if (slugRoute != null && nameRoute != null &&
            slugRoute.subject == nameRoute.subject && slugRoute.branch == null) {
          return nameRoute;
        }
        return slugRoute ?? nameRoute;
      }
    }
    return _aliases[_key(name)];
  }

  bool eligible(Question q, CombinedStream stream) =>
      q.examinations.any((e) => examStreams[e.id] == stream.key) ||
      (demoStreams[q.id]?.contains(stream.key) ?? false);

  String sourceLabel(Question q, CombinedStream stream) {
    final matching = q.examinations.where((e) => examStreams[e.id] == stream.key);
    final labels = matching
        .map((e) => '${e.name} · ${e.year}${e.demo ? ' · Demo (not PYQ)' : ''}')
        .toSet().toList()..sort(naturalCompare);
    if (demoStreams[q.id]?.contains(stream.key) == true) {
      labels.add('Demo practice (not PYQ)');
    }
    return labels.join(' / ');
  }

  bool matchesRoute(CombinedRoute? route, CombinedSubject subject, String? branch) {
    if (route == null || route.subject != subject.key) return false;
    if (branch == null) return true;
    final valid = subject.branches.any((b) => b.key == route.branch);
    return branch == unassignedBranch.key ? !valid : route.branch == branch;
  }

  List<Question> items(CombinedStream stream, CombinedSubject subject, [String? branch]) =>
      questions.where((q) => combinedSubjects(stream).any((s) => s.key == subject.key) && eligible(q, stream) &&
          matchesRoute(route(q.subjectId, q.topicId, q.subject), subject, branch))
          .toList();

  List<Question> unplacedItems(CombinedStream stream) =>
      questions.where((q) => eligible(q, stream) &&
          !combinedSubjects(stream).any((s) =>
              matchesRoute(route(q.subjectId, q.topicId, q.subject), s, null)))
          .toList();

  List<CombinedTopic> topicList(CombinedStream stream, CombinedSubject subject, [String? branch]) {
    if (!combinedSubjects(stream).any((s) => s.key == subject.key)) return [];
    final labels = <String, String>{};
    final groups = <String, List<Question>>{};
    for (final t in topics) {
      final id = t['id'] as String;
      if (!matchesRoute(route(t['subject_id'] as String?, id), subject, branch)) {
        continue;
      }
      labels[id] = t['name'] as String;
      groups[id] = [];
    }
    for (final q in items(stream, subject, branch)) {
      final key = q.topicId ?? (q.topic.isEmpty ? uncategorizedTopic : 'name:${q.subject}:${q.topic}');
      labels.putIfAbsent(key, () => q.topic.isEmpty ? 'Uncategorized questions' : q.topic);
      (groups[key] ??= []).add(q);
    }
    final result = labels.entries
        .map((e) => CombinedTopic(e.key, e.value, groups[e.key]!)).toList();
    result.sort((a, b) {
      if (a.key.isEmpty) return b.key.isEmpty ? 0 : 1;
      if (b.key.isEmpty) return -1;
      final order = naturalCompare(a.label, b.label);
      return order == 0 ? a.key.compareTo(b.key) : order;
    });
    return result;
  }
}
