import 'package:flutter/material.dart';

import '../core/design/design_tokens.dart';

class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(StudyDesign.spaceLarge),
    children: [
      const LinearProgressIndicator(semanticsLabel: 'Loading study content'),
      const SizedBox(height: 20),
      for (final h in [100.0, 150.0, 80.0, 80.0, 80.0])
        Container(
          height: h,
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(StudyDesign.cardRadius),
          ),
        ),
    ],
  );
}
