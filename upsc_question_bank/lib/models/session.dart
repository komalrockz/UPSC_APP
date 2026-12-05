import '../core/utils/natural_sort.dart';

import 'package:flutter/foundation.dart';

import '../services/supabase_service.dart';
import 'question.dart';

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
  final answers = <String, AnswerResult>{};
  final bookmarks = <String>{};
  List<Question> questions = [];
  List<String> subjects = [];
  List<Map<String, dynamic>> subjectCatalog = [],
      topicCatalog = [],
      examCatalog = [];
  bool _refreshing = false;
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

  Future<void> load() async {
    if (_refreshing || busy) return;
    _refreshing = true;
    loading = true;
    error = null;
    emit();
    try {
      checkUser();
      final c = SupabaseService.client;
      final subjectRows = await _pages(
        (a, b) async => await c
            .from('subjects')
            .select('id,name')
            .eq('is_active', true)
            .order('sort_order')
            .order('id')
            .range(a, b),
      );
      final topicRows = await _pages(
        (a, b) async => await c
            .from('topics')
            .select('id,name,subject_id')
            .eq('is_active', true)
            .order('sort_order')
            .order('id')
            .range(a, b),
      );
      final examRows = await _pages(
        (a, b) async => await c
            .from('examination_subjects')
            .select(
              'subject_id,examination_id,examinations(id,name,exam_year,is_demo)',
            )
            .order('subject_id')
            .order('examination_id')
            .range(a, b),
      );
      final rows = await _pages(
        (a, b) async => await c
            .from('questions')
            .select(
              'id, question_text, exam_year, difficulty, is_premium, subjects!inner(name), topics!questions_topic_subject_fk(name), question_options(id, option_text, option_order), question_exam_links(examinations(id,name,exam_year,is_demo))',
            )
            .eq('status', 'published')
            .order('id')
            .range(a, b),
      );
      final saved = await _pages(
        (a, b) async => await c
            .from('bookmarks')
            .select('question_id')
            .eq('user_id', userId)
            .order('question_id')
            .range(a, b),
      );
      final attempts = await _pages(
        (a, b) async => await c
            .from('attempts')
            .select('id, question_id, is_correct, attempted_at')
            .eq('user_id', userId)
            .order('attempted_at', ascending: false)
            .order('id')
            .range(a, b),
      );
      final now = DateTime.now().toUtc().toIso8601String();
      final entitlements = await c
          .from('subscriptions')
          .select('id')
          .eq('user_id', userId)
          .eq('status', 'active')
          .lte('starts_at', now)
          .gt('expires_at', now)
          .limit(1);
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
    } catch (e, stackTrace) {
      debugPrint('DATA LOAD ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      error = 'Unable to load your data: $e';
    } finally {
      _refreshing = false;
      loading = false;
      emit();
    }
  }

  Future<void> answer(Question q, int index) async {
    if (busy || answers.containsKey(q.id)) return;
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
    if (busy) return;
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
