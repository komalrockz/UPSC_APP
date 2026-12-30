import 'package:flutter/material.dart';

/// Shared visual summary. The caller supplies the correct denominator for its
/// metric (accuracy vs practice score vs question coverage).
class StudyScorePanel extends StatelessWidget {
  final String label, value, detail;
  final double fraction;
  final List<({String label, String value, Color? color})> metrics;
  const StudyScorePanel({
    super.key, required this.label, required this.value, required this.detail,
    required this.fraction, required this.metrics,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final foreground = dark ? const Color(0xFFF4F5FF) : const Color(0xFF252B50);
    final muted = dark ? const Color(0xFFBFC9E3) : const Color(0xFF566080);
    final accent = dark ? const Color(0xFFA5B4FC) : const Color(0xFF5146CD);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.primary.withValues(alpha: 0.25)),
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
            Text(label, style: theme.textTheme.labelLarge?.copyWith(color: muted)),
            const SizedBox(height: 4),
            Text(value, style: theme.textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w800, color: foreground, height: 1.18,
            )),
            const SizedBox(height: 4),
            Text(detail, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
          ])),
          const SizedBox(width: 12),
          SizedBox(width: 66, height: 66, child: ExcludeSemantics(
            child: CircularProgressIndicator(
              value: fraction.clamp(0.0, 1.0).toDouble(),
              strokeWidth: 5, strokeCap: StrokeCap.round,
              color: accent, backgroundColor: accent.withValues(alpha: 0.18),
            ),
          )),
        ]),
        if (metrics.isNotEmpty) ...[
          const SizedBox(height: 14),
          Divider(height: 1, color: muted.withValues(alpha: 0.22)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 18, runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            children: [
              for (final metric in metrics)
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(metric.value, style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800, color: metric.color ?? foreground,
                  )),
                  Text(metric.label, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                ]),
            ],
          ),
        ],
      ]),
    );
  }
}
