import 'package:flutter/material.dart';
import 'pinned_study_list.dart';

class LearningRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final VoidCallback onTap;
  const LearningRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.42)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 62),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  if (leading != null) ...[
                    SizedBox(
                      width: 38, height: 38,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: IconTheme.merge(
                          data: IconThemeData(color: colors.primary, size: 20),
                          child: Center(child: leading),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium?.copyWith(height: 1.35)),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant, height: 1.45,
                        )),
                      ],
                    ],
                  )),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SubjectList extends StatelessWidget {
  final List<String> subjects;
  final ValueChanged<String> onSelect;
  final Future<void> Function()? onRefresh;
  const SubjectList({
    super.key,
    required this.subjects,
    required this.onSelect,
    this.onRefresh,
  });
  @override
  Widget build(BuildContext context) {
    return PinnedStudyList(
      onRefresh: onRefresh,
      header: [
        Text('Subjects', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('${subjects.length} subjects', style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        )),
      ],
      children: [
        if (subjects.isEmpty)
          const LearningEmpty(message: 'No subjects available.'),
        for (final subject in subjects)
            LearningRow(
              title: subject,
              leading: Icon(subjectIcons[subjects.indexOf(subject) % subjectIcons.length]),
              onTap: () => onSelect(subject),
            ),
      ],
    );
  }
}

class YearSelector extends StatelessWidget {
  final List<int> years;
  final ValueChanged<int> onSelect;
  const YearSelector({super.key, required this.years, required this.onSelect});
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final year in years)
        LearningRow(leading: const Icon(Icons.calendar_today_outlined), title: '$year', onTap: () => onSelect(year)),
    ],
  );
}

const subjectIcons = <IconData>[
  Icons.account_balance_outlined,
  Icons.hub_outlined,
  Icons.history_edu,
  Icons.public,
  Icons.bar_chart,
  Icons.science_outlined,
  Icons.eco_outlined,
  Icons.computer,
  Icons.calculate_outlined,
  Icons.psychology_outlined,
  Icons.newspaper,
  Icons.translate,
  Icons.menu_book_outlined,
];

class LearningEmpty extends StatelessWidget {
  final String message;
  final VoidCallback? retry;
  const LearningEmpty({super.key, required this.message, this.retry});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            retry == null ? Icons.inbox_outlined : Icons.cloud_off_outlined,
            size: 48,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          if (retry != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: retry, child: const Text('Retry')),
          ],
        ],
      ),
    ),
  );
}
