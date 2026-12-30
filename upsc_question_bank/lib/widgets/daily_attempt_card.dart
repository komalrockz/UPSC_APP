import 'package:flutter/material.dart';

import '../models/daily_test_attempt.dart';
import '../models/question_paper.dart';

/// Displays the saved practice score, not a competitive exam rank.
class DailyAttemptCard extends StatelessWidget {
  final DailyTestAttempt attempt;
  final VoidCallback? onReview;
  const DailyAttemptCard({super.key, required this.attempt, this.onReview});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final run = attempt.run;
    final total = run.paper.questions.length;
    final fraction = total == 0 ? 0.0 : run.correct / total;
    final stamp = attempt.submittedAt.toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );
    final date = MaterialLocalizations.of(context).formatMediumDate(stamp);
    final time = stamp.toIso8601String().substring(11, 16);
    final green = theme.brightness == Brightness.dark
        ? Colors.green.shade300 : Colors.green.shade800;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(attempt.test.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              '${attempt.test.subject} · ${attempt.test.date}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (attempt.test.demo) const Text('Demo practice (not PYQ)'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Practice score', style: theme.textTheme.labelMedium?.copyWith(color: colors.onPrimaryContainer)),
                  const SizedBox(height: 3),
                  Text('${run.correct} / $total', style: theme.textTheme.headlineMedium?.copyWith(
                    color: colors.onPrimaryContainer, fontWeight: FontWeight.w800,
                  )),
                  Text('No negative marking', style: theme.textTheme.bodySmall?.copyWith(color: colors.onPrimaryContainer)),
                ])),
                const SizedBox(width: 10),
                SizedBox(width: 60, height: 60, child: Stack(alignment: Alignment.center, children: [
                  ExcludeSemantics(child: SizedBox.expand(child: CircularProgressIndicator(
                    value: fraction, strokeWidth: 4, strokeCap: StrokeCap.round,
                    color: colors.primary, backgroundColor: colors.onPrimaryContainer.withValues(alpha: .15),
                  ))),
                  Padding(padding: const EdgeInsets.all(8), child: FittedBox(fit: BoxFit.scaleDown,
                    child: Text('${(fraction * 100).round()}%', style: theme.textTheme.titleMedium?.copyWith(color: colors.onPrimaryContainer)),
                  )),
                ])),
              ]),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 18,
              runSpacing: 12,
              children: [
                _Metric(label: 'Correct', value: run.correct, color: green),
                _Metric(label: 'Incorrect', value: run.incorrect, color: colors.error),
                _Metric(label: 'Skipped', value: run.unattempted, color: colors.onSurfaceVariant),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 6),
            Text('Submitted $date · $time IST', style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text('Time taken: ${paperClock(run.elapsedSeconds)}', style: theme.textTheme.bodySmall),
            if (onReview != null) ...[
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: onReview,
                icon: const Icon(Icons.fact_check_outlined),
                label: const Text('View result'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _Metric({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$value', style: Theme.of(context).textTheme.titleLarge?.copyWith(
        color: color, fontWeight: FontWeight.bold,
      )),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
