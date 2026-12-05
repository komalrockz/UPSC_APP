import 'package:flutter/material.dart';

import '../models/session.dart';
import '../services/supabase_service.dart';
import 'library_screen.dart';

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
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 36,
                  child: Text(
                    email.isEmpty ? '?' : email[0].toUpperCase(),
                    style: theme.textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: 16),
                Text('UPSC Aspirant', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(email, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                Chip(
                  label: Text(
                    session.premium ? 'Premium member' : 'Free membership',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text('MY LEARNING', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              for (final item in [
                ('Saved questions', 'Bookmarks', Icons.bookmark_outline),
                ('Practice history', 'Attempt history', Icons.history),
              ])
                ListTile(
                  leading: Icon(item.$3),
                  title: Text(item.$1),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          LibraryScreen(session: session, mode: item.$2),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text('SETTINGS', style: theme.textTheme.labelLarge),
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
              if (context.mounted)
                Navigator.of(context).popUntil((route) => route.isFirst);
            } catch (_) {
              if (context.mounted)
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sign out failed. Retry.')),
                );
            }
          },
        ),
        const SizedBox(height: 24),
        Text(
          'Version 0.8.2',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}
