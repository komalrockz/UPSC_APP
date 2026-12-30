import '../core/utils/natural_sort.dart';

import 'package:flutter/foundation.dart';

import '../services/supabase_service.dart';
import 'question.dart';
import 'display_titles.dart';
import 'dashboard_sections.dart';

class AnswerResult {
  final int selected, correct;
  final bool isCorrect;
  final String explanation;
  const AnswerResult(
    this.selected,
    this.correct,
    this.isCorrect,
    this.explanation,
  );
}

class PracticeSession extends ChangeNotifier {
  final String userId;
  PracticeSession(this.userId);
  String subscriptionBannerTitle = 'Subscribe Now';
  String subscriptionBannerMessage = 'Unlock your full preparation potential';
  DisplayTitles displayTitles = const DisplayTitles.empty();
  DashboardSections dashboardSections = const DashboardSections.defaults();

  String subjectTitle(String canonical, [String? id]) {
    if (id == null) {
      for (final row in subjectCatalog) {
        if (row['name'] == canonical) { id = row['id'] as String?; break; }
      }
    }
    return displayTitles.label('subject', id, canonical);
  }

  String topicTitle(String canonical, {String? id, String? subject}) {
    if (id == null && subject != null) {
      final ids = subjectCatalog.where((r) => r['name'] == subject).map((r) => r['id']).toSet();
      for (final row in topicCatalog) {
        if (row['name'] == canonical && ids.contains(row['subject_id'])) {
          id = row['id'] as String?; break;
        }
      }
    }
    return displayTitles.label('topic', id, canonical);
  }

  String examTitle(ExamOccurrence exam) =>
      displayTitles.label('exam', exam.id, exam.name);

  final answers = <String, AnswerResult>{};
  final bookmarks = <String>{};
  List<Question> questions = [];
  List<String> subjects = [];
  List<Map<String, dynamic>> subjectCatalog = [],
      topicCatalog = [],
      examCatalog = [];
  Future<void>? _inFlight;
  final Stopwatch _cacheAge = Stopwatch();
  static const cacheLifetime = Duration(seconds: 60);

  bool get hasFreshData => _cacheAge.isRunning &&
      _cacheAge.elapsed < cacheLifetime && error == null;

  // Navigation may reuse a recent snapshot; explicit refresh always reloads.
  Future<void> ensureLoaded() => load(force: false);
  int total = 0, correct = 0, today = 0;
  final history = <Map<String, dynamic>>[];
  Future<List<Map<String, dynamic>>> _pages(
    Future<List<Map<String, dynamic>>> Function(int, int) fetch,
  ) async {
    final result = <Map<String, dynamic>>[];
    for (var offset = 0; ; offset += 100) {
      checkUser();
      final page = await fetch(offset, offset + 99);
      result.addAll(page);
      if (page.length < 100) return result;
    }
  }

  Set<String> get unresolvedMistakeIds {
    // History is newest-first, both after load and after submission.
    final seen = <String>{};
    final mistakes = <String>{};
    for (final attempt in history) {
      final id = attempt['question_id'] as String;
      if (seen.add(id) && attempt['is_correct'] == false) {
        mistakes.add(id);
      }
    }
    return mistakes;
  }

  void updateStats() {
    total = history.length;
    correct = history.where((r) => r['is_correct'] == true).length;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    today = history
        .where(
          (r) =>
              !DateTime.parse(r['attempted_at'] as String)
                  .toLocal()
                  .isBefore(start),
        )
        .length;
  }

  bool loading = true, busy = false, premium = false, _disposed = false;
  String? error;
  void emit() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void checkUser() {
    if (_disposed || SupabaseService.client.auth.currentUser?.id != userId) {
      throw StateError('Session changed');
    }
  }

  Future<void> load({bool force = true}) {
    if (_disposed) return Future<void>.value();
    final pending = _inFlight;
    if (pending != null) return pending;
    if (busy || (!force && hasFreshData)) return Future<void>.value();
    final request = Future<void>.microtask(_loadSnapshot);
    _inFlight = request;
    loading = true;
    error = null;
    emit();
    return request;
  }

  Future<void> _loadSnapshot() async {
    try {
      checkUser();
      final c = SupabaseService.client;
      // Optional labels never prevent the core question bank from loading.
      try {
        final titleRows = await _pages(
          (a,b) async => await c.from('app_display_titles')
              .select('kind,item_key,title').order('kind').order('item_key').range(a,b),
        );
        checkUser();
        displayTitles = DisplayTitles.fromRows(titleRows);
      } catch (e) {
        debugPrint('Display title refresh failed; retaining last known titles.');
      }
      checkUser();
      try {
        final dashboardRows = await _pages(
          (a,b) async => await c.from('app_dashboard_sections')
              .select('section_key,sort_order,is_visible').order('section_key').range(a,b),
        );
        checkUser();
        dashboardSections = DashboardSections.fromRows(dashboardRows);
      } catch (e) {
        debugPrint('Dashboard layout refresh failed; retaining last known layout.');
      }
      checkUser();
      // Optional subscription presentation: an unavailable migration must not
      // stop the existing question bank from loading.
      try {
        final result = await c.rpc('subscription_student_v43');
        checkUser();
        final banner = (result as Map)['banner'] as Map?;
        if (banner != null) {
          subscriptionBannerTitle = banner['title'] as String;
          subscriptionBannerMessage = banner['message'] as String;
        }
      } catch (_) {
        debugPrint('Subscription banner unavailable; using existing text.');
      }
      checkUser();
      final subjectFuture = _pages(
        (a, b) async => await c
            .from('subjects')
            .select('id,name,slug')
            .eq('is_active', true)
            .order('sort_order')
            .order('id')
            .range(a, b),
      );
      final topicFuture = _pages(
        (a, b) async => await c
            .from('topics')
            .select('id,name,subject_id')
            .eq('is_active', true)
            .order('sort_order')
            .order('id')
            .range(a, b),
      );
      final examFuture = _pages(
        (a, b) async => await c
            .from('examination_subjects')
            .select(
              'subject_id,examination_id,examinations(id,name,exam_year,is_demo)',
            )
            .order('subject_id')
            .order('examination_id')
            .range(a, b),
      );
      final questionFuture = _pages(
        (a, b) async => await c
            .from('questions')
            .select(
              'id, question_text, exam_year, difficulty, is_premium, subjects!inner(id,name), topics!questions_topic_subject_fk(id,name), question_options(id, option_text, option_order), question_exam_links(examinations(id,name,exam_year,is_demo))',
            )
            .eq('status', 'published')
            .order('id')
            .range(a, b),
      );
      final savedFuture = _pages(
        (a, b) async => await c
            .from('bookmarks')
            .select('question_id')
            .eq('user_id', userId)
            .order('question_id')
            .range(a, b),
      );
      final attemptsFuture = _pages(
        (a, b) async => await c
            .from('attempts')
            .select('id, question_id, is_correct, attempted_at')
            .eq('user_id', userId)
            .order('attempted_at', ascending: false)
            .order('id')
            .range(a, b),
      );
      final now = DateTime.now().toUtc().toIso8601String();
      final entitlementFuture = (() async => await c
          .from('subscriptions')
          .select('id')
          .eq('user_id', userId)
          .eq('status', 'active')
          .lte('starts_at', now)
          .gt('expires_at', now)
          .limit(1))();
      final datasets = await Future.wait<dynamic>([
        subjectFuture, topicFuture, examFuture, questionFuture,
        savedFuture, attemptsFuture, entitlementFuture,
      ]);
      final subjectRows = datasets[0] as List<Map<String, dynamic>>;
      final topicRows = datasets[1] as List<Map<String, dynamic>>;
      final examRows = datasets[2] as List<Map<String, dynamic>>;
      final rows = datasets[3] as List<Map<String, dynamic>>;
      final saved = datasets[4] as List<Map<String, dynamic>>;
      final attempts = datasets[5] as List<Map<String, dynamic>>;
      final entitlements = datasets[6] as List;
      checkUser();
      subjectCatalog = subjectRows;
      topicCatalog = topicRows;
      examCatalog = examRows;
      questions = rows.map(Question.fromJson).toList();
      subjects = subjectRows.map((r) => r['name'] as String).toList()
        ..sort(naturalCompare);
      bookmarks
        ..clear()
        ..addAll(saved.map((r) => r['question_id'] as String));
      history
        ..clear()
        ..addAll(attempts);
      updateStats();
      premium = entitlements.isNotEmpty;
      _cacheAge
        ..reset()
        ..start();
    } catch (e, stackTrace) {
      debugPrint('DATA LOAD ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      error = 'Unable to load your data: $e';
    } finally {
      _inFlight = null;
      loading = false;
      emit();
    }
  }

  Future<void> answer(Question q, int index) async {
    if (busy || loading || answers.containsKey(q.id)) return;
    checkUser();
    busy = true;
    emit();
    try {
      final result = await SupabaseService.client.rpc(
        'submit_answer',
        params: {'p_question_id': q.id, 'p_option_id': q.optionIds[index]},
      ) as Map;
      checkUser();
      final ok = result['is_correct'] as bool;
      answers[q.id] = AnswerResult(
        index,
        q.optionIds.indexOf(result['correct_option_id'] as String),
        ok,
        result['explanation'] as String,
      );
      history.insert(0, {
        'id': result['attempt_id'],
        'question_id': q.id,
        'is_correct': ok,
        'attempted_at': DateTime.now().toUtc().toIso8601String(),
      });
      updateStats();
    } finally {
      busy = false;
      emit();
    }
  }

  Future<void> toggle(String id) async {
    if (busy || loading) return;
    checkUser();
    busy = true;
    emit();
    try {
      final c = SupabaseService.client;
      if (bookmarks.contains(id)) {
        await c
            .from('bookmarks')
            .delete()
            .eq('user_id', userId)
            .eq('question_id', id);
        checkUser();
        bookmarks.remove(id);
      } else {
        await c.from('bookmarks').insert({
          'user_id': userId,
          'question_id': id,
        });
        checkUser();
        bookmarks.add(id);
      }
    } finally {
      busy = false;
      emit();
    }
  }
}
