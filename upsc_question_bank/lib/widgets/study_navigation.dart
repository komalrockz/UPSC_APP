import 'dart:math' as math;

import 'package:flutter/material.dart';

enum StudyDestination {
  home, practice, material, progress, dailyTests, bookmarks, mistakes, profile, subscription,
}

class StudyDrawer extends StatelessWidget {
  final String email;
  final bool premium, membershipLoading, dark;
  final int selectedTab;
  final ValueChanged<StudyDestination> onDestination;
  final ValueChanged<bool> onThemeChanged;

  const StudyDrawer({
    super.key, required this.email, required this.premium,
    required this.membershipLoading, required this.dark, required this.selectedTab,
    required this.onDestination, required this.onThemeChanged,
  });

  void _open(BuildContext context, StudyDestination destination) {
    Navigator.of(context).pop();
    onDestination(destination);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final width = math.min(344.0, MediaQuery.sizeOf(context).width - 32);
    return Drawer(
      width: width,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(23)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
          children: [
            Row(children: [
              Icon(Icons.school_outlined, size: 25, color: c.primary),
              const SizedBox(width: 9),
              Expanded(child: Text('MPSC PYQ Mantra', style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ))),
              IconButton(
                tooltip: 'Close menu',
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, size: 20, color: c.onSurfaceVariant),
              ),
            ]),
            const SizedBox(height: 12),
            Material(
              color: c.primaryContainer,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const ValueKey('drawer-profile'),
                onTap: () => _open(context, StudyDestination.profile),
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Row(children: [
                    CircleAvatar(
                      radius: 21,
                      backgroundColor: c.onPrimaryContainer.withValues(alpha: .12),
                      foregroundColor: c.onPrimaryContainer,
                      child: Text(email.trim().isEmpty ? '?' : email.trim()[0].toUpperCase(),
                        style: theme.textTheme.titleLarge?.copyWith(color: c.onPrimaryContainer)),
                    ),
                    const SizedBox(width: 11),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(email.isEmpty ? 'Student profile' : email,
                        maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: c.onPrimaryContainer, fontWeight: FontWeight.w700, height: 1.3,
                        )),
                      const SizedBox(height: 5),
                      Text(membershipLoading ? 'Checking membership' : premium ? 'Premium member' : 'Free membership',
                        style: theme.textTheme.bodySmall?.copyWith(color: c.onPrimaryContainer)),
                    ])),
                    const SizedBox(width: 5),
                    Icon(Icons.chevron_right_rounded, size: 19, color: c.onPrimaryContainer),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 20),
            _SectionLabel('Study'),
            _DrawerRow(
              icon: Icons.home_outlined, label: 'Home', selected: selectedTab == 0,
              onTap: () => _open(context, StudyDestination.home),
            ),
            _DrawerRow(
              icon: Icons.layers_outlined, label: 'Practice', selected: selectedTab == 1,
              onTap: () => _open(context, StudyDestination.practice),
            ),
            _DrawerRow(
              icon: Icons.auto_stories_outlined, label: 'Study Material', selected: selectedTab == 2,
              onTap: () => _open(context, StudyDestination.material),
            ),
            _DrawerRow(
              icon: Icons.bar_chart_rounded, label: 'Progress', selected: selectedTab == 3,
              onTap: () => _open(context, StudyDestination.progress),
            ),
            _DrawerRow(
              icon: Icons.assignment_outlined, label: 'Daily Tests',
              onTap: () => _open(context, StudyDestination.dailyTests),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            _SectionLabel('My learning'),
            _DrawerRow(
              icon: Icons.bookmark_outline, label: 'Bookmarks',
              onTap: () => _open(context, StudyDestination.bookmarks),
            ),
            _DrawerRow(
              icon: Icons.refresh_rounded, label: 'Revise Mistakes',
              onTap: () => _open(context, StudyDestination.mistakes),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            _SectionLabel('Account'),
            _DrawerRow(
              icon: Icons.workspace_premium_outlined, label: 'My Subscription',
              onTap: () => _open(context, StudyDestination.subscription),
            ),
            _DrawerRow(
              icon: Icons.person_outline, label: 'Profile',
              onTap: () => _open(context, StudyDestination.profile),
            ),
            SwitchListTile(
              key: const ValueKey('drawer-dark-mode'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 11),
              secondary: Icon(dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                color: c.onSurfaceVariant, size: 22),
              title: Text('Dark mode', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              value: dark,
              onChanged: onThemeChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;
  const _SectionLabel(this.title);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(11, 0, 11, 5),
    child: Text(title, style: Theme.of(context).textTheme.labelMedium?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w700,
    )),
  );
}

class _DrawerRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  const _DrawerRow({required this.icon, required this.label, required this.onTap, this.selected = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: selected ? c.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Semantics(
            selected: selected,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 46),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                child: Row(children: [
                  Icon(icon, size: 22, color: selected ? c.onPrimaryContainer : c.onSurfaceVariant),
                  const SizedBox(width: 13),
                  Expanded(child: Text(label, style: theme.textTheme.bodyMedium?.copyWith(
                    color: selected ? c.onPrimaryContainer : c.onSurface,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ))),
                  if (selected) Container(
                    width: 6, height: 6,
                    decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class StudyBottomNavigation extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  const StudyBottomNavigation({super.key, required this.index, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(top: BorderSide(
        color: colors.outlineVariant.withValues(alpha: .55),
      ))),
      child: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: onSelect,
        height: 68.0 + (scale - 1).clamp(0.0, 1.0).toDouble() * 18,
        backgroundColor: colors.surface,
        indicatorColor: colors.primaryContainer,
        elevation: 0,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.layers_outlined), selectedIcon: Icon(Icons.layers_rounded), label: 'Practice'),
          NavigationDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(Icons.auto_stories_rounded), label: 'Notes'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart_rounded), label: 'Progress'),
        ],
      ),
    );
  }
}
