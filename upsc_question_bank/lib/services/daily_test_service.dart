import 'package:storage_client/storage_client.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/daily_test.dart';
import '../models/daily_test_attempt.dart';
import '../models/question_paper.dart';
import '../models/session.dart';
import 'supabase_service.dart';

class DailyTestService {
  Future<DailyCatalog> catalog(PracticeSession session) async {
    session.checkUser();
    final data = await SupabaseService.client.rpc('daily_test_catalog_v0107');
    session.checkUser();
    return DailyCatalog.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<(DailyTest, QuestionPaper)> prepare(
      PracticeSession session, String id) async {
    await session.load();
    if (session.loading || session.busy || session.error != null) {
      throw StateError('Could not refresh the question bank. Please retry.');
    }
    final fresh = await catalog(session);
    final matches = fresh.tests.where((t) => t.id == id);
    if (matches.isEmpty) throw StateError('This test is no longer available.');
    final test = matches.first;
    if (!test.released) throw StateError('Test unlocks at 10 AM IST.');
    if (test.premium && !session.premium) {
      throw StateError('Premium subscription required.');
    }
    final rows = await SupabaseService.client.from('daily_test_questions')
        .select('position,question_id').eq('test_id', id).order('position');
    session.checkUser();
    final paper = buildDailyPaper(test, rows.map(DailyLink.fromJson).toList(),
        session.questions, premium: session.premium);
    return (test, paper);
  }

  Future<void> saveAttempt(PracticeSession session, DailyTest test, PaperRun run) async {
    session.checkUser();
    // Duplicate retries of the same run are safe if the first write succeeded.
    await SupabaseService.client.from('daily_test_attempts').upsert({
      'user_id': session.userId, 'test_id': test.id,
      'started_at': run.startedAt.toUtc().toIso8601String(),
      'snapshot': DailyTestAttempt.snapshot(test, run),
    }, onConflict: 'user_id,test_id,started_at', ignoreDuplicates: true);
    session.checkUser();
  }

  Future<List<DailyTestAttempt>> history(PracticeSession session) async {
    final result = <DailyTestAttempt>[];
    for (var offset = 0; ; offset += 25) {
      session.checkUser();
      final rows = await SupabaseService.client.from('daily_test_attempts')
          .select('test_id,started_at,submitted_at,snapshot')
          .eq('user_id', session.userId)
          .order('submitted_at', ascending: false).order('started_at', ascending: false)
          .order('test_id').range(offset, offset + 24);
      session.checkUser();
      result.addAll(rows.map(DailyTestAttempt.fromRow));
      if (rows.length < 25) return result;
    }
  }

  Future<void> download(PracticeSession session, DailyTest test) async {
    session.checkUser();
    final fresh = await catalog(session);
    final matches = fresh.tests.where((t) => t.id == test.id);
    if (matches.isEmpty || !matches.first.released ||
        matches.first.pdfPath == null) {
      throw StateError('PDF is not available.');
    }
    final current = matches.first;
    final url = await SupabaseService.client.storage.from('daily-test-pdfs')
        .createSignedUrl(current.pdfPath!, 120,
          download: DownloadBehavior.named('daily-test-${current.date}.pdf'));
    session.checkUser();
    if (!await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
      throw StateError('Could not open the download link.');
    }
  }
}
