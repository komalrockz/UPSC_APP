import 'package:flutter/material.dart';

double _fraction(int attempted, int total) =>
    total <= 0 ? 0.0 : (attempted / total).clamp(0.0, 1.0).toDouble();

/// Compact, theme-aware progress summary. Counts are attempts, not mastery.
class StudyProgressOverview extends StatelessWidget {
  final int attempted, total;
  final String? detail;
  const StudyProgressOverview({
    super.key,
    required this.attempted,
    required this.total,
    this.detail,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final foreground = dark ? const Color(0xFFF5F4FF) : const Color(0xFF272550);
    final muted = dark ? const Color(0xFFBEC4E4) : const Color(0xFF53547B);
    final accent = dark ? const Color(0xFFA5B4FC) : const Color(0xFF5146CD);
    final fraction = _fraction(attempted, total);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF2C3157), Color(0xFF1B233B)]
              : const [Color(0xFFE6E7FF), Color(0xFFF5F5FE)],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your progress', style: theme.textTheme.labelLarge?.copyWith(
                  color: muted, fontWeight: FontWeight.w600,
                )),
                const SizedBox(height: 4),
                Text.rich(
                  TextSpan(
                    text: '$attempted',
                    children: [
                      TextSpan(text: ' / $total', style: TextStyle(
                        color: muted, fontSize: 19, fontWeight: FontWeight.w500,
                      )),
                    ],
                  ),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: foreground, fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text('Questions attempted', style: theme.textTheme.bodySmall?.copyWith(
                  color: muted, height: 1.4,
                )),
                if (detail != null && detail!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(detail!, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 72,
            height: 72,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ExcludeSemantics(child: SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: fraction,
                    strokeWidth: 5,
                    strokeCap: StrokeCap.round,
                    color: accent,
                    backgroundColor: accent.withValues(alpha: 0.18),
                  ),
                )),
                Padding(
                  padding: const EdgeInsets.all(11),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('${(fraction * 100).round()}%',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: foreground, fontWeight: FontWeight.w800,
                      )),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One continuous surface, rather than oversized bordered cards for every topic.
class StudyTopicGroup extends StatelessWidget {
  final List<Widget> rows;
  const StudyTopicGroup({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.45)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1, thickness: 1, indent: 62, endIndent: 14,
                color: colors.outlineVariant.withValues(alpha: 0.45),
              ),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class StudyTopicRow extends StatelessWidget {
  final String title;
  final int attempted, total;
  final int demoCount;
  final VoidCallback onTap;

  const StudyTopicRow({
    super.key, required this.title, required this.attempted,
    required this.total, required this.onTap, this.demoCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final complete = total > 0 && attempted >= total;
    final active = attempted > 0 && !complete;
    final fraction = _fraction(attempted, total);
    final green = theme.brightness == Brightness.dark
        ? const Color(0xFF86DDB5) : const Color(0xFF137A52);
    final statusColor = complete ? green : active ? colors.primary : colors.onSurfaceVariant;
    final summary = total == 0
        ? 'No questions yet'
        : '$attempted of $total attempted${demoCount > 0 ? ' · $demoCount demo' : ''}';
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 66),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              ExcludeSemantics(child: SizedBox(
                width: 34,
                height: 34,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: statusColor.withValues(alpha: complete || active ? 0.12 : 0.05),
                      ),
                    ),
                    if (active)
                      SizedBox.expand(child: CircularProgressIndicator(
                        value: fraction, strokeWidth: 2.5, strokeCap: StrokeCap.round,
                        color: statusColor, backgroundColor: statusColor.withValues(alpha: 0.18),
                      ))
                    else
                      Container(decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: statusColor.withValues(alpha: 0.32)),
                      )),
                    Icon(
                      complete ? Icons.check_rounded :
                      total == 0 ? Icons.remove_rounded :
                      active ? Icons.timelapse_rounded : Icons.menu_book_outlined,
                      color: statusColor,
                      size: 17,
                    ),
                  ],
                ),
              )),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Retain administrator-entered title (including any numbering).
                    Text(title, style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600, height: 1.32,
                    )),
                    const SizedBox(height: 4),
                    Text.rich(
                      TextSpan(
                        text: summary,
                        children: [
                          if (complete) TextSpan(
                            text: ' · All attempted',
                            style: TextStyle(color: green, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant, height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
