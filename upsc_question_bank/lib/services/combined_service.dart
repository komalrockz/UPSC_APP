import '../models/combined_syllabus.dart';
import '../models/session.dart';
import 'supabase_service.dart';

class CombinedMetadata {
  final Map<String, String> examStreams;
  final Map<String, Set<String>> demoStreams;
  final Map<String, CombinedRoute> topicRoutes;
  const CombinedMetadata(this.examStreams, this.demoStreams, this.topicRoutes);

  CombinedCatalog catalog(PracticeSession session) => CombinedCatalog(
    questions: session.questions,
    subjects: session.subjectCatalog,
    topics: session.topicCatalog,
    examStreams: examStreams,
    demoStreams: demoStreams,
    topicRoutes: topicRoutes,
  );

  static Future<CombinedMetadata> load(PracticeSession session) async {
    final c = SupabaseService.client;
    Future<List<Map<String, dynamic>>> pages(
      Future<List<Map<String, dynamic>>> Function(int, int) fetch,
    ) async {
      final rows = <Map<String, dynamic>>[];
      for (var start = 0; ; start += 100) {
        session.checkUser();
        final batch = await fetch(start, start + 99);
        rows.addAll(batch);
        if (batch.length < 100) return rows;
      }
    }

    final exams = await pages((a, b) async => await c
        .from('combined_exam_streams')
        .select('examination_id,stream')
        .order('examination_id')
        .range(a, b));
    final routes = await pages((a, b) async => await c
        .from('combined_topic_routes')
        .select('topic_id,section_key,branch_key')
        .order('topic_id')
        .range(a, b));
    final demos = await pages((a, b) async => await c
        .from('combined_demo_question_streams')
        .select('question_id,stream')
        .order('question_id')
        .order('stream')
        .range(a, b));
    session.checkUser();
    final demoStreams = <String, Set<String>>{};
    for (final row in demos) {
      (demoStreams[row['question_id'] as String] ??= {}).add(row['stream'] as String);
    }
    return CombinedMetadata(
      {for (final row in exams) row['examination_id'] as String: row['stream'] as String},
      demoStreams,
      {for (final row in routes)
        row['topic_id'] as String: CombinedRoute(
          row['section_key'] as String,
          row['branch_key'] as String?,
        )},
    );
  }
}
