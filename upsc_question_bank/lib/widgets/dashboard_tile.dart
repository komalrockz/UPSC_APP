import 'package:flutter/material.dart';

import '../core/design/responsive_layout.dart';
import '../core/design/design_tokens.dart';

class DashboardTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const DashboardTile({
    super.key,
    required this.title,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final iconColor = dark ? accent : const Color(0xFF263449);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(StudyDesign.cardRadius),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            DashboardLayout.labelInset,
            DashboardLayout.tileTop,
            DashboardLayout.labelInset,
            DashboardLayout.tileBottom,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: Container(
                  width: DashboardLayout.iconSize,
                  height: DashboardLayout.iconSize,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: dark ? 0.15 : 0.34),
                    borderRadius: BorderRadius.circular(StudyDesign.iconRadius),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
              ),
              const SizedBox(height: DashboardLayout.labelGap),
              Expanded(
                child: Align(
                  alignment: Alignment.center,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: DashboardLayout.labelStyle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
