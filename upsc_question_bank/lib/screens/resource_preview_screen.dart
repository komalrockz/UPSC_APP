import 'package:flutter/material.dart';

import 'home_screen.dart';
import '../widgets/learning_grid.dart';

class ResourcePreviewScreen extends StatelessWidget {
  final bool downloads;
  const ResourcePreviewScreen({super.key, required this.downloads});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (downloads) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.download_outlined,
                size: 56,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text('Your downloads', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text(
                'Downloaded study materials will appear here. Offline downloads are not enabled yet.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Choose an examination', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text('Syllabus preview — content will be added later.'),
        const SizedBox(height: 16),
        for (final name in [
          'Combined Group B & C Prelims',
          'Combined Group B & C Mains',
          'Rajyaseva Prelims',
          'Rajyaseva Mains',
        ])
          LearningRow(
            leading: const Icon(Icons.menu_book_outlined),
            title: name,
            onTap: () => openUiPreview(context, name),
          ),
      ],
    );
  }
}
