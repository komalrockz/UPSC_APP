import 'package:flutter/material.dart';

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
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        leading: leading,
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
      const Divider(height: 1),
    ],
  );
}

class SubjectList extends StatefulWidget {
  final List<String> subjects;
  final ValueChanged<String> onSelect;
  const SubjectList({
    super.key,
    required this.subjects,
    required this.onSelect,
  });
  @override
  State<SubjectList> createState() => _SubjectListState();
}

class _SubjectListState extends State<SubjectList> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        TextField(
          onChanged: (value) => setState(() => query = value),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search subjects',
          ),
        ),
        const SizedBox(height: 12),
        if (!widget.subjects.any(
          (s) => s.toLowerCase().contains(query.trim().toLowerCase()),
        ))
          const LearningEmpty(message: 'No matching subjects.'),
        for (final subject in widget.subjects)
          if (subject.toLowerCase().contains(query.trim().toLowerCase()))
            LearningRow(
              title: subject,
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  subjectIcons[widget.subjects.indexOf(subject) %
                      subjectIcons.length],
                  color: colors.primary,
                ),
              ),
              onTap: () => widget.onSelect(subject),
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
        LearningRow(title: '$year', onTap: () => onSelect(year)),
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
