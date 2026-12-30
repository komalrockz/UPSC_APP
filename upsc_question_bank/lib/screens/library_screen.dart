import '../widgets/study_app_bar.dart';
import '../widgets/study_dropdown.dart';
import '../widgets/pinned_study_list.dart';
import '../widgets/learning_grid.dart';
import 'package:flutter/material.dart';

import '../models/session.dart';
import 'practice_screen.dart';

class LibraryScreen extends StatefulWidget {
  final PracticeSession session;
  final String mode;
  const LibraryScreen({
    super.key,
    required this.session,
    this.mode = 'All questions',
  });
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String subject = '', topic = '', year = '', difficulty = '';
  int limit = 30;
  String attemptFilter = '';

  Widget filter(
    String label,
    String value,
    Iterable<String> values,
    ValueChanged<String> change, {
    VoidCallback? refresh,
  }) => StudyDropdown(
    label: label, value: value, values: values,
    onChanged: (v) => setState(() {
      change(v);
      limit = 30;
      refresh?.call();
    }),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: StudyAppBar(title: Text(widget.mode)),
    body: ListenableBuilder(
      listenable: widget.session,
      builder: (context, _) {
        final s = widget.session;
        // The catalogue can change after a refresh; clear stale filter values.
        if (subject.isNotEmpty && !s.subjects.contains(subject)) { subject = ''; topic = ''; }
        if (topic.isNotEmpty && !s.questions.any((q) => q.topic == topic &&
            (subject.isEmpty || q.subject == subject))) {
          topic = '';
        }
        if (year.isNotEmpty && !s.questions.any((q) => q.year?.toString() == year)) year = '';
        if (difficulty.isNotEmpty && !const ['easy','medium','hard'].contains(difficulty)) difficulty = '';

        final incorrect = s.unresolvedMistakeIds;
        final revising = widget.mode == 'Incorrect questions';
        final attempted = s.history.map((r) => r['question_id']).toSet();
        final items = s.questions
            .where(
              (q) =>
                  (widget.mode != 'Bookmarks' || s.bookmarks.contains(q.id)) &&
                  (widget.mode != 'Incorrect questions' ||
                      incorrect.contains(q.id)) &&
                  (widget.mode != 'Attempt history' ||
                      attempted.contains(q.id)) &&
                  (attemptFilter != 'Unattempted' || !attempted.contains(q.id)) &&
                  (attemptFilter != 'Attempted' || attempted.contains(q.id)) &&
                  (attemptFilter != 'Needs revision' || incorrect.contains(q.id)) &&
                  (subject.isEmpty || q.subject == subject) &&
                  (topic.isEmpty || q.topic == topic) &&
                  (year.isEmpty || q.year.toString() == year) &&
                  (difficulty.isEmpty || q.difficulty == difficulty),
            )
            .toList();
        void startPractice(int startIndex) {
          if (s.busy || items.isEmpty) return;
          final selected = revising
              ? [...items.skip(startIndex), ...items.take(startIndex)]
              : [items[startIndex]];
          for (final q in selected) {
            s.answers.remove(q.id);
          }
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PracticeScreen(items: selected, session: s),
            ),
          );
        }

        return PinnedStudyList(
          padding: const EdgeInsets.all(16),
          header: [

            OutlinedButton.icon(
              icon: const Icon(Icons.tune),
              label: Text(
                'Filters (${[subject, topic, year, difficulty, attemptFilter].where((v) => v.isNotEmpty).length})',
              ),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                showDragHandle: true,
                builder: (sheet) => StatefulBuilder(
                  builder: (context, modalSet) => SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Filter questions',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 16),
                        filter('Subject', subject, s.subjects, (v) {
                          subject = v;
                          topic = '';
                        }, refresh: () => modalSet(() {})),
                        const SizedBox(height: 16),
                        filter(
                          'Topic',
                          topic,
                          s.questions
                              .where(
                                (q) => subject.isEmpty || q.subject == subject,
                              )
                              .map((q) => q.topic),
                          (v) => topic = v,
                          refresh: () => modalSet(() {}),
                        ),
                        const SizedBox(height: 16),
                        filter(
                          'Year',
                          year,
                          s.questions
                              .where((q) => q.year != null)
                              .map((q) => q.year.toString()),
                          (v) => year = v,
                          refresh: () => modalSet(() {}),
                        ),
                        const SizedBox(height: 16),
                        filter(
                          'Difficulty',
                          difficulty,
                          ['easy', 'medium', 'hard'],
                          (v) => difficulty = v,
                          refresh: () => modalSet(() {}),
                        ),
                        const SizedBox(height: 16),
                        filter('Practice status', attemptFilter,
                          ['Unattempted', 'Attempted', 'Needs revision'],
                          (v) => attemptFilter = v, refresh: () => modalSet(() {})),
                        const SizedBox(height: 20),
                        OutlinedButton(
                          onPressed: () {
                            setState(() {
                              subject = topic = year = difficulty = attemptFilter = '';
                              limit = 30;
                            });
                            modalSet(() {});
                          },
                          child: const Text('Reset filters'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(sheet),
                          child: const Text('Done'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('${items.length} questions'),
          ],
          children: [
            if (!revising && items.isNotEmpty)
              FilledButton.icon(
                onPressed: s.busy ? null : () {
                  final selected = items.take(50).toList();
                  for (final q in selected) { s.answers.remove(q.id); }
                  Navigator.push(context, MaterialPageRoute(builder: (_) =>
                    PracticeScreen(items: selected, session: s)));
                },
                icon: const Icon(Icons.play_arrow),
                label: Text('Practise ${items.length > 50 ? 50 : items.length} matching questions'),
              ),
            if (revising && items.isNotEmpty) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: s.busy ? null : () => startPractice(0),
                icon: const Icon(Icons.play_arrow),
                label: Text('Revise all (${items.length})'),
              ),
            ],
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  revising && incorrect.isEmpty
                      ? 'All mistakes corrected! Keep practising.'
                      : 'No matching accessible questions.',
                ),
              ),
            ...items
                .take(limit)
                .map(
                  (q) => LearningRow(
                    title: q.prompt.trim(),
                    subtitle: '${q.subject} · ${q.difficulty}',
                    leading: Icon(s.bookmarks.contains(q.id) ? Icons.bookmark : Icons.quiz_outlined),
                    onTap: () => startPractice(items.indexOf(q)),
                  ),
                ),
            if (items.length > limit)
              OutlinedButton(
                onPressed: () => setState(() => limit += 30),
                child: const Text('Show more'),
              ),
          ],
        );
      },
    ),
  );
}
