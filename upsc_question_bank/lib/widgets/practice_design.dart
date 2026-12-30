import 'package:flutter/material.dart';

enum PracticeQuestionStatus { unattempted, correct, incorrect, skipped }

String practiceStatusLabel(PracticeQuestionStatus status) => switch (status) {
  PracticeQuestionStatus.unattempted => 'Unattempted',
  PracticeQuestionStatus.correct => 'Correct',
  PracticeQuestionStatus.incorrect => 'Incorrect',
  PracticeQuestionStatus.skipped => 'Skipped',
};

Color practiceStatusColor(BuildContext context, PracticeQuestionStatus status) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return switch (status) {
    PracticeQuestionStatus.correct => Color(dark ? 0xFF86DDB5 : 0xFF137A52),
    PracticeQuestionStatus.incorrect => Color(dark ? 0xFFF3A4B1 : 0xFFAE2944),
    PracticeQuestionStatus.skipped => Color(dark ? 0xFFF3CF79 : 0xFF95610C),
    PracticeQuestionStatus.unattempted => Theme.of(context).colorScheme.onSurfaceVariant,
  };
}

class PracticeProgressHeader extends StatelessWidget {
  final int index, total;
  final String difficulty;
  final VoidCallback? onJump;
  const PracticeProgressHeader({
    super.key, required this.index, required this.total,
    required this.difficulty, this.onJump,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            TextButton(
              key: const ValueKey('practice-question-picker'),
              onPressed: onJump,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                minimumSize: const Size(48, 44),
                foregroundColor: colors.onSurface,
                backgroundColor: colors.surface,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(Icons.grid_view_rounded, size: 18, color: colors.primary),
                  Text('Question ${index + 1} of $total',
                    style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                  Icon(Icons.expand_more_rounded, size: 18, color: colors.onSurfaceVariant),
                ],
              ),
            ),
            if (difficulty.trim().isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  color: colors.primary.withValues(alpha: 0.08),
                ),
                child: Text(
                  difficulty.substring(0, 1).toUpperCase() + difficulty.substring(1),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.primary, fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        LinearProgressIndicator(
          value: total == 0 ? 0.0 : (index + 1) / total,
          minHeight: 4,
          borderRadius: BorderRadius.circular(4),
          color: colors.primary,
          backgroundColor: colors.onSurfaceVariant.withValues(alpha: 0.12),
          semanticsLabel: 'Question position',
        ),
      ],
    );
  }
}

Future<int?> showPracticeQuestionPicker(
  BuildContext context, {
  required int current,
  required List<PracticeQuestionStatus> statuses,
}) => showModalBottomSheet<int>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (sheetContext) {
    final theme = Theme.of(sheetContext);
    final colors = theme.colorScheme;
    final scale = MediaQuery.textScalerOf(sheetContext).scale(16) / 16;
    return SafeArea(
      top: false,
      child: FractionallySizedBox(
        heightFactor: 0.78,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text('Jump to question', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 14, runSpacing: 8,
              children: [
                for (final status in PracticeQuestionStatus.values)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.circle, size: 9,
                      color: practiceStatusColor(sheetContext, status)),
                    const SizedBox(width: 5),
                    Text(practiceStatusLabel(status), style: theme.textTheme.bodySmall),
                  ]),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: [
                for (var i = 0; i < statuses.length; i++)
                  Tooltip(
                    message: 'Question ${i + 1}, ${practiceStatusLabel(statuses[i])}',
                    child: OutlinedButton(
                      key: ValueKey('practice-jump-$i'),
                      onPressed: () => Navigator.pop(sheetContext, i),
                      style: OutlinedButton.styleFrom(
                        minimumSize: Size(46 * scale.clamp(1.0, 1.8).toDouble(), 48),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        backgroundColor: practiceStatusColor(sheetContext, statuses[i]).withValues(alpha: 0.10),
                        foregroundColor: practiceStatusColor(sheetContext, statuses[i]),
                        side: BorderSide(
                          color: i == current ? colors.primary :
                            practiceStatusColor(sheetContext, statuses[i]).withValues(alpha: 0.30),
                          width: i == current ? 2 : 1,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('${i + 1}', style: theme.textTheme.labelLarge),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  },
);

enum PracticeOptionState { idle, selected, correct, incorrect }

class PracticeOptionTile extends StatelessWidget {
  final int index;
  final String text;
  final PracticeOptionState state;
  final bool chosen, locked;
  final VoidCallback? onTap;

  const PracticeOptionTile({
    super.key, required this.index, required this.text,
    required this.state, required this.chosen, required this.locked, this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final correct = state == PracticeOptionState.correct;
    final wrong = state == PracticeOptionState.incorrect;
    final active = state != PracticeOptionState.idle;
    final accent = correct
        ? practiceStatusColor(context, PracticeQuestionStatus.correct)
        : wrong
        ? practiceStatusColor(context, PracticeQuestionStatus.incorrect)
        : active ? colors.primary : colors.onSurfaceVariant;
    final feedback = correct
        ? (chosen ? 'Correct · Your answer' : 'Correct answer')
        : wrong ? 'Your answer · Incorrect' : null;
    // Preserve admin text. If it already starts with a numbered/lettered
    // option marker, do not add a second letter badge.
    final hasPrefix = RegExp(r'^\s*(?:\([0-9०-९A-Da-d]+\)|[0-9०-९A-Da-d]+[.)])\s*').hasMatch(text);
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Semantics(
        button: true,
        selected: chosen,
        enabled: !locked && onTap != null,
        child: Material(
          color: active ? Color.alphaBlend(accent.withValues(alpha: 0.07), colors.surface) : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: active ? accent.withValues(alpha: 0.70) :
                colors.outlineVariant.withValues(alpha: 0.42),
              width: state == PracticeOptionState.selected ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: locked ? null : onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: 28, height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active ? accent.withValues(alpha: 0.14) : Colors.transparent,
                          border: Border.all(color: accent.withValues(alpha: active ? 0.55 : 0.35)),
                        ),
                        alignment: Alignment.center,
                        child: correct || wrong || active || hasPrefix
                            ? Icon(
                                correct ? Icons.check_rounded : wrong ? Icons.close_rounded :
                                active ? Icons.radio_button_checked : Icons.circle_outlined,
                                size: 16, color: accent,
                              )
                            : FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(String.fromCharCode(65 + index),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: accent, fontWeight: FontWeight.w700,
                                  )),
                              ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(text, style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500, height: 1.42,
                          )),
                          if (feedback != null) ...[
                            const SizedBox(height: 5),
                            Text(feedback, style: theme.textTheme.labelMedium?.copyWith(
                              color: accent, fontWeight: FontWeight.w700, height: 1.3,
                            )),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PracticeActionBar extends StatelessWidget {
  final String primaryLabel;
  final bool submitting;
  final VoidCallback? onPrimary, onPrevious, onSkip;
  final bool showSkip;
  const PracticeActionBar({
    super.key, required this.primaryLabel, required this.submitting,
    required this.onPrimary, required this.onPrevious, required this.onSkip,
    required this.showSkip,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final primary = FilledButton(
      key: const ValueKey('practice-primary'),
      onPressed: onPrimary,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      child: submitting
          ? const SizedBox(width: 20, height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : Text(primaryLabel, textAlign: TextAlign.center),
    );
    final previous = IconButton.outlined(
      tooltip: 'Previous',
      onPressed: onPrevious,
      icon: const Icon(Icons.arrow_back_rounded),
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        side: BorderSide(color: colors.outlineVariant),
      ),
    );
    final skip = TextButton(
      onPressed: onSkip,
      child: const Text('Skip'),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.55))),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: LayoutBuilder(builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
            if (constraints.maxWidth < 230 * scale && showSkip) {
              return Row(children: [
                previous,
                const SizedBox(width: 8),
                Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(width: double.infinity, child: primary),
                  skip,
                ])),
              ]);
            }
            return Row(children: [
              previous,
              const SizedBox(width: 10),
              Expanded(child: primary),
              if (showSkip) ...[const SizedBox(width: 4), skip],
            ]);
          }),
        ),
      ),
    );
  }
}

class PracticeResultSummary extends StatelessWidget {
  final int correct, incorrect, remaining;
  const PracticeResultSummary({
    super.key, required this.correct, required this.incorrect, required this.remaining,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final submitted = correct + incorrect;
    final accuracy = submitted == 0 ? 0.0 : correct / submitted;
    final green = practiceStatusColor(context, PracticeQuestionStatus.correct);
    final red = practiceStatusColor(context, PracticeQuestionStatus.incorrect);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF293153), Color(0xFF1A2338)]
              : const [Color(0xFFE9E9FC), Color(0xFFF5F5FE)],
        ),
        border: Border.all(color: colors.primary.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Accuracy', style: theme.textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(submitted == 0 ? '—' : '${(accuracy * 100).round()}%',
                  style: theme.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800)),
                Text('$submitted of ${submitted + remaining} submitted',
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
              ],
            )),
            const SizedBox(width: 12),
            SizedBox(width: 64, height: 64, child: ExcludeSemantics(
              child: CircularProgressIndicator(
                value: accuracy, strokeWidth: 6, strokeCap: StrokeCap.round,
                color: colors.primary, backgroundColor: colors.primary.withValues(alpha: 0.16),
              ),
            )),
          ]),
          const SizedBox(height: 18),
          Divider(color: colors.outlineVariant.withValues(alpha: 0.40)),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16, runSpacing: 10,
            children: [
              _ResultMetric(label: 'Correct', count: correct, color: green),
              _ResultMetric(label: 'Incorrect', count: incorrect, color: red),
              _ResultMetric(label: 'Not submitted', count: remaining, color: colors.onSurfaceVariant),
            ],
          ),
        ],
      ),
    );
  }
}

class _ResultMetric extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _ResultMetric({required this.label, required this.count, required this.color});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$count', style: Theme.of(context).textTheme.titleLarge?.copyWith(
        color: color, fontWeight: FontWeight.w800,
      )),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
