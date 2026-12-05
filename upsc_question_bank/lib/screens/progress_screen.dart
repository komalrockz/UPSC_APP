import 'package:flutter/material.dart';

import '../models/session.dart';
import 'library_screen.dart';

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
      Widget metric(String label, String value, Color color) => Expanded(
        child: Column(
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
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
            card(
              Column(
                children: [
                  Row(
                    children: [
                      metric('Total attempted', '$total', colors.onSurface),
                      Container(width: 1, height: 48, color: track),
                      metric(
                        'Accuracy',
                        total == 0 ? '—' : '${(ratio * 100).round()}%',
                        colors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      height: 10,
                      child: LayoutBuilder(
                        builder: (context, constraints) => Stack(
                          children: [
                            Container(color: total == 0 ? track : red),
                            if (ratio > 0)
                              Container(
                                width: constraints.maxWidth * ratio,
                                color: green,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$correct Correct',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${total - correct} Incorrect',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            card(
              Row(
                children: [
                  metric('Today', '${session.today}', colors.onSurface),
                  metric(
                    'Saved',
                    '${session.bookmarks.length}',
                    colors.onSurface,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Subject performance', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('Accessible questions', style: theme.textTheme.bodySmall),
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
                                subject,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              rows.isEmpty ? '—' : '$count/${rows.length}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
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
            FilledButton.icon(
              onPressed: () => open('Incorrect questions'),
              icon: const Icon(Icons.refresh, size: 24),
              label: const Text('Revise Mistakes'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 56),
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (final mode in ['Attempt history', 'Bookmarks'])
              Card(
                child: ListTile(
                  leading: Icon(
                    mode == 'Bookmarks'
                        ? Icons.bookmark_outline
                        : Icons.history,
                  ),
                  title: Text(mode),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => open(mode),
                ),
              ),
          ],
        ),
      );
    },
  );
}
