import '../widgets/study_app_bar.dart';
import 'package:flutter/material.dart';
import '../models/question_paper.dart';
import '../models/session.dart';
import '../widgets/learning_grid.dart';
import '../widgets/loading_skeleton.dart';
import 'paper_test_screen.dart';

class QuestionPapersScreen extends StatelessWidget {
  final PracticeSession session;
  final int? year;
  const QuestionPapersScreen({super.key, required this.session, this.year});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final selectedYear = year;
      final papers = selectedYear == null ? <QuestionPaper>[] : papersForYear(
        year: selectedYear,
        questions: session.questions,
        examCatalog: session.examCatalog,
        premium: session.premium,
      );
      return Scaffold(
        appBar: StudyAppBar(title: Text(selectedYear == null ? 'All Question Papers' : '$selectedYear · Question Papers')),
        body: SafeArea(
          child: session.loading
            ? const LoadingSkeleton()
            : session.error != null
              ? LearningEmpty(message: 'Could not load question papers. Check your connection.', retry: session.load)
              : RefreshIndicator(
                onRefresh: session.load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    Text(selectedYear == null ? 'Select year · वर्ष निवडा' : 'Select examination · परीक्षा निवडा',
                      style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    if (selectedYear == null)
                      for (final y in paperYears)
                        LearningRow(
                          leading: const Icon(Icons.calendar_month_outlined),
                          title: '$y',
                          onTap: () => Navigator.push(context, MaterialPageRoute(
                            builder: (_) => QuestionPapersScreen(session: session, year: y),
                          )),
                        ),
                    if (selectedYear != null && papers.isEmpty)
                      const LearningEmpty(message: 'No examination papers have been assigned to this year yet.'),
                    for (final p in papers)
                      LearningRow(
                        leading: const Icon(Icons.description_outlined),
                        title: p.exam.name,
                        subtitle: p.subtitle,
                        onTap: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => PaperInstructionsScreen(session: session, paper: p),
                        )),
                      ),
                  ],
                ),
              ),
        ),
      );
    },
  );
}

class PaperInstructionsScreen extends StatelessWidget {
  final PracticeSession session;
  final QuestionPaper paper;
  const PaperInstructionsScreen({super.key, required this.session, required this.paper});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: StudyAppBar(title: const Text('Test Instructions')),
    body: SafeArea(child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(paper.title, style: Theme.of(context).textTheme.headlineSmall),
        if (paper.exam.demo)
          const Text('Demo practice — not an original previous-year paper.'),
        const SizedBox(height: 16),
        Card(child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 22, runSpacing: 12,
              children: [
                _PaperFact(icon: Icons.quiz_outlined, title: '${paper.questions.length}', label: 'Available questions'),
                const _PaperFact(icon: Icons.timer_outlined, title: '60 min', label: 'Practice time limit'),
                const _PaperFact(icon: Icons.check_circle_outline, title: 'MCQ', label: 'Type'),
              ],
            ),
            if (paper.lockedCount > 0 || paper.invalidCount > 0) ...[
              const SizedBox(height: 12),
              const Divider(),
              if (paper.lockedCount > 0)
                Text('${paper.lockedCount} premium questions excluded'),
              if (paper.invalidCount > 0)
                Text('${paper.invalidCount} questions without valid options excluded'),
            ],
          ]),
        )),
        const SizedBox(height: 16),
        Text('Instructions · सूचना', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        for (final item in const [
          'Choose or change an answer before submitting.',
          'Skip questions or mark them for review, and navigate using the question numbers.',
          'Answers and explanations are hidden until final submission.',
          'The test submits automatically when the time expires.',
          'Each correct answer counts as one point. No negative marking is applied in this practice version.',
          'This practice test uses the available mapped question bank, not a guarantee of a complete official paper.',
        ])
          Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.check_circle_outline, size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(child: Text(item)),
            ],
          )),
        const SizedBox(height: 12),
        if (paper.questions.isEmpty)
          const LearningEmpty(message: 'No accessible questions for this examination yet.'),
        FilledButton.icon(
          onPressed: paper.questions.isEmpty ? null : () => Navigator.push<void>(
            context, MaterialPageRoute(builder: (_) => PaperTestScreen(session: session, paper: paper)),
          ),
          icon: const Icon(Icons.play_arrow),
          label: const Text('Start Test'),
        ),
      ],
    )),
  );
}

class _PaperFact extends StatelessWidget {
  final IconData icon;
  final String title, label;
  const _PaperFact({required this.icon, required this.title, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: theme.colorScheme.primary, size: 21),
      const SizedBox(height: 6),
      Text(title, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      Text(label, style: theme.textTheme.bodySmall),
    ]);
  }
}
