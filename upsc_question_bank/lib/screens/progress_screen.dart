import 'package:flutter/material.dart';

import '../models/session.dart';
import 'library_screen.dart';
import '../widgets/study_score_panel.dart';
import '../widgets/learning_grid.dart';

class ProgressScreen extends StatelessWidget {
  final PracticeSession session;
  const ProgressScreen({super.key, required this.session});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      final dark = theme.brightness == Brightness.dark;
      final green = dark ? const Color(0xFF6EE7B7) : const Color(0xFF047857);
      final red = dark ? const Color(0xFFFDA4AF) : const Color(0xFFBE123C);
      final track = dark ? const Color(0xFF354156) : const Color(0xFFE2E8F0);
      final attemptedIds = session.history.map((r) => r['question_id']).toSet();
      final accessible = session.questions.length;
      final covered = session.questions.where((q) => attemptedIds.contains(q.id)).length;
      final mistakes = session.unresolvedMistakeIds;
      final visibleMistakes = session.questions.where((q) => mistakes.contains(q.id)).length;
      final total = session.total;
      final correct = session.correct;
      final ratio = total == 0
          ? 0.0
          : (correct / total).clamp(0.0, 1.0).toDouble();
      void open(String mode) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LibraryScreen(session: session, mode: mode),
        ),
      );
      Widget card(Widget child) => Card(
        margin: EdgeInsets.zero,
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      );
      return RefreshIndicator(
        onRefresh: session.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            StudyScorePanel(
              label: 'Practice accuracy',
              value: total == 0 ? '—' : '${(ratio * 100).round()}%',
              detail: '$total submitted attempts',
              fraction: ratio,
              metrics: [
                (label: 'Correct', value: '$correct', color: green),
                (label: 'Incorrect', value: '${total - correct}', color: red),
                (label: 'Saved', value: '${session.bookmarks.length}', color: null),
              ],
            ),
            const SizedBox(height: 14),
            card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Question bank coverage', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text('$covered of $accessible accessible questions attempted',
                style: theme.textTheme.bodySmall),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: accessible == 0 ? 0.0 : covered / accessible,
                minHeight: 5, borderRadius: BorderRadius.circular(5),
              ),
            ])),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => open('Incorrect questions'),
              icon: const Icon(Icons.refresh_rounded),
              label: Text('Revise mistakes ($visibleMistakes)'),
            ),
            const SizedBox(height: 24),
            Text('Subject performance', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('Accuracy across attempts and unique question coverage', style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            for (final subject in session.subjects) ...[
              Builder(
                builder: (context) {
                  final ids = session.questions
                      .where((q) => q.subject == subject)
                      .map((q) => q.id)
                      .toSet();
                  final rows = session.history
                      .where((r) => ids.contains(r['question_id']))
                      .toList();
                  final covered = ids.where(attemptedIds.contains).length;
                  final count = rows
                      .where((r) => r['is_correct'] == true)
                      .length;
                  final name = subject.toLowerCase();
                  final icon = name.contains('polit')
                      ? Icons.account_balance_outlined
                      : name.contains('geograph')
                      ? Icons.public
                      : name.contains('history')
                      ? Icons.history_edu_outlined
                      : name.contains('econom')
                      ? Icons.show_chart
                      : name.contains('environment')
                      ? Icons.eco_outlined
                      : name.contains('science')
                      ? Icons.science_outlined
                      : Icons.menu_book_outlined;
                  final accent =
                      name.contains('geograph') || name.contains('environment')
                      ? green
                      : name.contains('history')
                      ? (dark
                            ? const Color(0xFFFCD34D)
                            : const Color(0xFF92400E))
                      : colors.primary;
                  return card(
                    Column(
                      children: [
                        Row(
                          children: [
                            Icon(icon, color: accent, size: 26),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                session.subjectTitle(subject),
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              rows.isEmpty ? '—' : '${(100 * count / rows.length).round()}% accuracy',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('$covered of ${ids.length} questions attempted',
                          style: theme.textTheme.bodySmall),
                        const SizedBox(height: 14),
                        LinearProgressIndicator(
                          value: rows.isEmpty ? 0 : count / rows.length,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(6),
                          backgroundColor: track,
                          color: accent,
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 12),
            Text('Your library', style: theme.textTheme.titleLarge),
            const SizedBox(height: 10),
            for (final mode in ['Attempt history', 'Bookmarks'])
              LearningRow(
                leading: Icon(mode == 'Bookmarks' ? Icons.bookmark_outline : Icons.history),
                title: mode, onTap: () => open(mode),
              ),
          ],
        ),
      );
    },
  );
}
