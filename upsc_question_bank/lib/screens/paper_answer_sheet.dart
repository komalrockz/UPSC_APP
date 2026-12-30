import 'package:flutter/material.dart';

import '../models/question.dart';
import '../models/question_paper.dart';
import '../models/session.dart' show AnswerResult;
import '../widgets/explanation_images.dart';
import '../widgets/practice_design.dart';
import '../widgets/study_app_bar.dart';

enum _ReviewFilter { all, incorrect, correct, unanswered }

String _filterLabel(_ReviewFilter filter) => switch (filter) {
  _ReviewFilter.all => 'All',
  _ReviewFilter.incorrect => 'Incorrect',
  _ReviewFilter.correct => 'Correct',
  _ReviewFilter.unanswered => 'Unanswered',
};

PracticeQuestionStatus _status(AnswerResult? grade) => grade == null
    ? PracticeQuestionStatus.unattempted
    : grade.isCorrect ? PracticeQuestionStatus.correct : PracticeQuestionStatus.incorrect;

String _statusLabel(AnswerResult? grade) => grade == null
    ? 'Unanswered'
    : grade.isCorrect ? 'Correct' : 'Incorrect';

IconData _statusIcon(AnswerResult? grade) => grade == null
    ? Icons.remove_rounded
    : grade.isCorrect ? Icons.check_rounded : Icons.close_rounded;

class PaperAnswerSheet extends StatefulWidget {
  final PaperRun run;
  const PaperAnswerSheet({super.key, required this.run});

  @override
  State<PaperAnswerSheet> createState() => _PaperAnswerSheetState();
}

class _PaperAnswerSheetState extends State<PaperAnswerSheet> {
  _ReviewFilter filter = _ReviewFilter.all;

  bool _matches(AnswerResult? grade) => switch (filter) {
    _ReviewFilter.all => true,
    _ReviewFilter.incorrect => grade != null && !grade.isCorrect,
    _ReviewFilter.correct => grade?.isCorrect == true,
    _ReviewFilter.unanswered => grade == null,
  };

  @override
  Widget build(BuildContext context) {
    final run = widget.run;
    final theme = Theme.of(context);
    if (!run.complete) {
      return Scaffold(
        appBar: StudyAppBar(title: const Text('Answer Sheet')),
        body: const Center(child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Complete the test submission before reviewing answers.', textAlign: TextAlign.center),
        )),
      );
    }

    final questions = run.paper.questions;
    final indices = [
      for (var i = 0; i < questions.length; i++)
        if (_matches(run.grade(questions[i]))) i,
    ];
    final counts = <_ReviewFilter, int>{
      _ReviewFilter.all: questions.length,
      _ReviewFilter.incorrect: run.incorrect,
      _ReviewFilter.correct: run.correct,
      _ReviewFilter.unanswered: run.unattempted,
    };

    return Scaffold(
      appBar: StudyAppBar(title: const Text('Answer Sheet')),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: indices.length + 1,
          itemBuilder: (context, row) {
            if (row == 0) {
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _AnswerOverview(run: run),
                const SizedBox(height: 22),
                Text('Review questions', style: theme.textTheme.titleLarge),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 7, runSpacing: 6,
                  children: [
                    for (final item in _ReviewFilter.values)
                      ChoiceChip(
                        key: ValueKey('review-filter-${item.name}'),
                        label: Text('${_filterLabel(item)} ${counts[item]}'),
                        selected: filter == item,
                        showCheckmark: false,
                        selectedColor: theme.colorScheme.primaryContainer,
                        labelStyle: theme.textTheme.labelMedium?.copyWith(
                          color: filter == item ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide(color: filter == item
                          ? theme.colorScheme.primary.withValues(alpha: .5)
                          : theme.colorScheme.outlineVariant.withValues(alpha: .5)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        onSelected: (_) => setState(() => filter = item),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (indices.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
                    child: Column(children: [
                      Icon(Icons.inbox_outlined, size: 34, color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(height: 8),
                      Text(filter == _ReviewFilter.all ? 'No questions to review' :
                        'No ${_filterLabel(filter).toLowerCase()} questions', textAlign: TextAlign.center),
                      if (filter != _ReviewFilter.all)
                        TextButton(onPressed: () => setState(() => filter = _ReviewFilter.all),
                          child: const Text('Show all questions')),
                    ]),
                  ),
              ]);
            }
            final index = indices[row - 1];
            final question = questions[index];
            return _QuestionReviewCard(
              key: ValueKey('review-question-$index'),
              index: index,
              question: question,
              grade: run.grade(question),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => _AnswerReviewDetail(
                  run: run, indices: List<int>.unmodifiable(indices), initialPosition: row - 1,
                )),
              ),
            );
          },
        ),
      ))),
    );
  }
}

class _AnswerOverview extends StatelessWidget {
  final PaperRun run;
  const _AnswerOverview({required this.run});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final c = theme.colorScheme;
    final foreground = dark ? const Color(0xFFF4F5FF) : const Color(0xFF252B50);
    final muted = dark ? const Color(0xFFBFC9E3) : const Color(0xFF566080);
    final accent = dark ? const Color(0xFFA5B4FC) : const Color(0xFF5146CD);
    final total = run.paper.questions.length;
    final fraction = total == 0 ? 0.0 : run.correct / total;
    final green = practiceStatusColor(context, PracticeQuestionStatus.correct);
    final red = practiceStatusColor(context, PracticeQuestionStatus.incorrect);
    final neutral = dark ? const Color(0xFF626F91) : const Color(0xFFA8B3CD);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: .23)),
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF2C3457), Color(0xFF192338)]
              : const [Color(0xFFE7EBFF), Color(0xFFF6F7FF)],
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Practice score', style: theme.textTheme.labelLarge?.copyWith(color: muted)),
            const SizedBox(height: 5),
            Text('${run.correct} / $total', style: theme.textTheme.headlineLarge?.copyWith(
              color: foreground, fontWeight: FontWeight.w800, height: 1.18,
            )),
            const SizedBox(height: 5),
            Text('${run.answered} of $total answered', style: theme.textTheme.bodySmall?.copyWith(color: muted)),
          ])),
          const SizedBox(width: 14),
          SizedBox(width: 70, height: 70, child: Stack(alignment: Alignment.center, children: [
            ExcludeSemantics(child: SizedBox.expand(child: CircularProgressIndicator(
              value: fraction, strokeWidth: 5, strokeCap: StrokeCap.round,
              color: accent, backgroundColor: accent.withValues(alpha: .18),
            ))),
            Padding(padding: const EdgeInsets.all(10), child: FittedBox(fit: BoxFit.scaleDown,
              child: Text('${(fraction * 100).round()}%', style: theme.textTheme.titleLarge?.copyWith(color: foreground)),
            )),
          ])),
        ]),
        const SizedBox(height: 15),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: SizedBox(height: 6, child: total == 0 ? ColoredBox(color: neutral) :
            Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (run.correct > 0) Expanded(flex: run.correct, child: ColoredBox(color: green)),
              if (run.incorrect > 0) Expanded(flex: run.incorrect, child: ColoredBox(color: red)),
              if (run.unattempted > 0) Expanded(flex: run.unattempted, child: ColoredBox(color: neutral)),
            ])),
        ),
        const SizedBox(height: 13),
        Wrap(spacing: 17, runSpacing: 10, alignment: WrapAlignment.spaceBetween, children: [
          _SummaryMetric(label: 'Correct', count: run.correct, color: green, muted: muted),
          _SummaryMetric(label: 'Incorrect', count: run.incorrect, color: red, muted: muted),
          _SummaryMetric(label: 'Unanswered', count: run.unattempted, color: c.onSurface, muted: muted),
        ]),
      ]),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final int count;
  final Color color, muted;
  const _SummaryMetric({required this.label, required this.count, required this.color, required this.muted});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$count', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color, fontWeight: FontWeight.w800)),
      Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted)),
    ],
  );
}

class _QuestionReviewCard extends StatelessWidget {
  final int index;
  final Question question;
  final AnswerResult? grade;
  final VoidCallback onTap;
  const _QuestionReviewCard({
    super.key, required this.index, required this.question, required this.grade, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = practiceStatusColor(context, _status(grade));

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: colors.outlineVariant.withValues(alpha: .5)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: accent.withValues(alpha: .12),
                ),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(6),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(
                  '${index + 1}'.padLeft(2, '0'),
                  style: theme.textTheme.titleMedium?.copyWith(color: accent, fontWeight: FontWeight.w700),
                )),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(question.prompt.trim(), maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(height: 1.35)),
                const SizedBox(height: 5),
                Row(children: [
                  Icon(_statusIcon(grade), size: 16, color: accent),
                  const SizedBox(width: 4),
                  Expanded(child: Text(_statusLabel(grade), style: theme.textTheme.labelMedium?.copyWith(
                    color: accent, fontWeight: FontWeight.w600,
                  ))),
                ]),
              ])),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant, size: 20),
            ]),
          ),
        ),
      ),
    );
  }
}

class _AnswerReviewDetail extends StatefulWidget {
  final PaperRun run;
  final List<int> indices;
  final int initialPosition;
  const _AnswerReviewDetail({required this.run, required this.indices, required this.initialPosition});

  @override
  State<_AnswerReviewDetail> createState() => _AnswerReviewDetailState();
}

class _AnswerReviewDetailState extends State<_AnswerReviewDetail> {
  late int position = widget.initialPosition;

  @override
  Widget build(BuildContext context) {
    final run = widget.run;
    final total = run.paper.questions.length;
    final index = widget.indices[position];
    final q = run.paper.questions[index];
    final answer = run.grade(q);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = practiceStatusColor(context, _status(answer));
    final canNext = position + 1 < widget.indices.length;

    return Scaffold(
      appBar: StudyAppBar(title: Text('Question ${index + 1} of $total')),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          key: ValueKey('answer-detail-${q.id}'),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Align(alignment: Alignment.centerLeft, child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(color: accent.withValues(alpha: .12), borderRadius: BorderRadius.circular(10)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(_statusIcon(answer), size: 19, color: accent),
                const SizedBox(width: 6),
                Flexible(child: Text(_statusLabel(answer), style: theme.textTheme.labelLarge?.copyWith(color: accent))),
              ]),
            )),
            const SizedBox(height: 16),
            SelectableText(q.prompt.trim(), style: theme.textTheme.titleLarge?.copyWith(
              height: 1.48, fontWeight: FontWeight.w600,
            )),
            const SizedBox(height: 18),
            for (var i = 0; i < q.options.length; i++)
              PracticeOptionTile(
                key: ValueKey('review-option-$i'), index: i, text: q.options[i],
                chosen: answer?.selected == i, locked: true,
                state: answer?.correct == i ? PracticeOptionState.correct
                  : answer?.selected == i ? PracticeOptionState.incorrect : PracticeOptionState.idle,
              ),
            const SizedBox(height: 10),
            if (answer == null)
              Container(
                decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.all(16),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.info_outline, color: colors.primary, size: 22),
                  const SizedBox(width: 10),
                  Expanded(child: Text(
                    'You did not answer this question. The grading service only returns correct answers and explanations for submitted answers. Review it through All Questions practice.',
                    style: theme.textTheme.bodyMedium,
                  )),
                ]),
              )
            else
              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: colors.primary.withValues(alpha: .25)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.lightbulb_outline_rounded, color: colors.primary, size: 21),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Explanation', style: theme.textTheme.titleMedium)),
                  ]),
                  const SizedBox(height: 12),
                  SelectableText(answer.explanation.trim().isEmpty
                    ? 'No text explanation available.' : answer.explanation,
                    style: theme.textTheme.bodyLarge?.copyWith(height: 1.55)),
                  ExplanationImages(key: ValueKey(q.id), questionId: q.id),
                ]),
              ),
          ],
        ),
      ))),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          border: Border(top: BorderSide(color: colors.outlineVariant.withValues(alpha: .55))),
        ),
        child: SafeArea(top: false, minimum: const EdgeInsets.only(bottom: 8),
          child: Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 4), child:
            Row(children: [
              Expanded(child: OutlinedButton(
                key: const ValueKey('review-previous'),
                onPressed: position == 0 ? null : () => setState(() => position--),
                child: const Text('Previous', textAlign: TextAlign.center),
              )),
              const SizedBox(width: 10),
              Expanded(child: FilledButton(
                key: const ValueKey('review-next'),
                onPressed: () {
                  if (canNext) {
                    setState(() => position++);
                  } else {
                    Navigator.pop(context);
                  }
                },
                child: Text(canNext ? 'Next question' : 'Back to list', textAlign: TextAlign.center),
              )),
            ]),
          ),
        ),
      ),
    );
  }
}
