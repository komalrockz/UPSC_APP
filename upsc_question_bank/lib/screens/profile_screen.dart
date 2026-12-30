import 'package:flutter/material.dart';

import '../models/session.dart';
import '../services/supabase_service.dart';
import 'library_screen.dart';
import 'subscription_screen.dart';
import '../widgets/learning_grid.dart';

class ProfileScreen extends StatelessWidget {
  final PracticeSession session;
  final bool dark;
  final ValueChanged<bool> onTheme;
  const ProfileScreen({
    super.key,
    required this.session,
    required this.dark,
    required this.onTheme,
  });
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final email = SupabaseService.client.auth.currentUser?.email ?? 'Student';
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ListenableBuilder(listenable: session, builder: (context, _) {
          final colors = theme.colorScheme;
          return Container(
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CircleAvatar(radius: 25, backgroundColor: colors.onPrimaryContainer.withValues(alpha: .12),
                  foregroundColor: colors.onPrimaryContainer,
                  child: Text(email.isEmpty ? '?' : email[0].toUpperCase(),
                    style: theme.textTheme.titleLarge?.copyWith(color: colors.onPrimaryContainer))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Student profile', style: theme.textTheme.titleMedium?.copyWith(color: colors.onPrimaryContainer)),
                  Text(email, style: theme.textTheme.bodySmall?.copyWith(color: colors.onPrimaryContainer)),
                ])),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                Icon(session.premium ? Icons.workspace_premium_outlined : Icons.person_outline,
                  color: colors.onPrimaryContainer, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(session.premium ? 'Premium member' : 'Free membership',
                  style: theme.textTheme.labelLarge?.copyWith(color: colors.onPrimaryContainer))),
              ]),
            ]),
          );
        }),
        const SizedBox(height: 12),
        LearningRow(
          leading: const Icon(Icons.workspace_premium_outlined),
          title: 'My Subscription',
          onTap: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) =>
              SubscriptionScreen(userId: session.userId, refreshContent: session.load)));
          },
        ),
        const SizedBox(height: 24),
        Text('My learning', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final item in [
          ('Saved questions', 'Bookmarks', Icons.bookmark_outline),
          ('Practice history', 'Attempt history', Icons.history),
        ])
          LearningRow(
            leading: Icon(item.$3), title: item.$1,
            onTap: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => LibraryScreen(session: session, mode: item.$2),
            )),
          ),
        const SizedBox(height: 24),
        Text('Settings', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Dark mode'),
            value: theme.brightness == Brightness.dark,
            onChanged: onTheme,
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
          onPressed: () async {
            try {
              await SupabaseService.client.auth.signOut();
              if (context.mounted) {
                Navigator.of(context).popUntil((route) => route.isFirst);
              }
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sign out failed. Retry.')),
                );
              }
            }
          },
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
