import '../core/utils/natural_sort.dart';

import 'package:flutter/material.dart';

import '../models/session.dart';
import '../models/question.dart';
import 'all_questions_screen.dart' show subjectKey;
import 'practice_screen.dart';
import '../widgets/learning_grid.dart';
import '../widgets/loading_skeleton.dart';

class YearSubjectScreen extends StatelessWidget {
  final PracticeSession session;
  final String? subject;
  final int? year;
  const YearSubjectScreen({
    super.key,
    required this.session,
    this.subject,
    this.year,
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final items = session.questions
          .where(
            (q) =>
                subject == null ||
                subjectKey(q.subject) == subjectKey(subject!),
          )
          .toList();
      final exams = <String, ExamOccurrence>{};
      for (final q in items) {
        for (final e in q.examinations) {
          if (e.year == year) exams[e.id] = e;
        }
      }
      final ids = session.subjectCatalog
          .where((r) => r['name'] == subject)
          .map((r) => r['id'])
          .toSet();
      final years = <int>{};
      for (final row in session.examCatalog) {
        if (!ids.contains(row['subject_id'])) continue;
        final raw = row['examinations'];
        if (raw is! Map) continue;
        final e = ExamOccurrence.fromJson(Map<String, dynamic>.from(raw));
        years.add(e.year);
        if (e.year == year) exams[e.id] = e;
      }
      final yearList = years.toList()..sort((a, b) => b.compareTo(a));
      final ordered = exams.values.toList()
        ..sort((a, b) => naturalCompare(a.name, b.name));
      void open(String s, int? y) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              YearSubjectScreen(session: session, subject: s, year: y),
        ),
      );
      return Scaffold(
        appBar: AppBar(
          title: Text(
            subject == null
                ? 'Year & Subject Wise'
                : year == null
                ? subject!
                : '$subject · $year',
          ),
        ),
        body: SafeArea(
          child: session.loading
              ? const LoadingSkeleton()
              : session.error != null
              ? LearningEmpty(
                  message: 'Could not load questions. Check your connection and retry.',
                  retry: session.load,
                )
              : RefreshIndicator(
                  onRefresh: session.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                        subject == null
                            ? 'Select subject'
                            : year == null
                            ? 'Select year'
                            : 'Select test',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      if (subject == null)
                        SubjectList(
                          subjects: session.subjects,
                          onSelect: (s) => open(s, null),
                        ),
                      if (subject != null && year == null && yearList.isEmpty)
                        const LearningEmpty(
                          message: 'No tests assigned to this subject yet.',
                        ),
                      if (subject != null && year == null)
                        YearSelector(
                          years: yearList,
                          onSelect: (y) => open(subject!, y),
                        ),
                      if (year != null && ordered.isEmpty)
                        const LearningEmpty(
                          message:
                              'No tests assigned to this subject and year yet.',
                        ),
                      if (year != null)
                        for (final e in ordered)
                          Builder(
                            builder: (context) {
                              final questions = items
                                  .where(
                                    (q) =>
                                        q.examinations.any((x) => x.id == e.id),
                                  )
                                  .toList();
                              return LearningRow(
                                leading: const Icon(Icons.description_outlined),
                                title: e.name,
                                subtitle:
                                    '${questions.length} available questions${e.demo ? ' · Demo practice (not PYQ)' : ''}',
                                onTap: () {
                                  for (final q in questions) {
                                    session.answers.remove(q.id);
                                  }
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => PracticeScreen(
                                        items: questions,
                                        session: session,
                                        topicMode: true,
                                        topicTitle:
                                            '${e.name} ${e.year}${e.demo ? ' · Demo' : ''}',
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                    ],
                  ),
                ),
        ),
      );
    },
  );
}
