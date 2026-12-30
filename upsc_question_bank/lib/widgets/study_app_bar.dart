import 'package:flutter/material.dart';

/// Home navigation for ordinary pushed screens. The shell listens to this
/// revision so returning from non-home tabs also selects the dashboard.
class HomeNavigation {
  static final revision = ValueNotifier<int>(0);

  static void goHome(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    revision.value++;
  }
}

class HomeShortcut extends StatelessWidget {
  final bool enabled;
  final String? confirmation;
  const HomeShortcut({super.key, this.enabled = true, this.confirmation});

  Future<void> _go(BuildContext context) async {
    if (confirmation != null) {
      final approved = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Return Home?'),
          content: Text(confirmation!),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Home'),
            ),
          ],
        ),
      );
      if (approved != true || !context.mounted) return;
    }
    HomeNavigation.goHome(context);
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Home',
    onPressed: enabled ? () => _go(context) : null,
    icon: const Icon(Icons.home_outlined),
  );
}

/// A standard pinned app bar for pushed study screens. Active timed tests
/// explicitly hide the shortcut, so it cannot bypass their leave confirmation.
class StudyAppBar extends AppBar {
  StudyAppBar({
    super.key,
    required Widget title,
    super.leading,
    List<Widget>? actions,
    bool showHome = true,
    bool homeEnabled = true,
    String? homeConfirmation,
  }) : super(
         title: DefaultTextStyle.merge(
           maxLines: 1,
           overflow: TextOverflow.ellipsis,
           child: title,
         ),
         titleSpacing: 8,
         actions: [
           ...?actions,
           if (showHome)
             HomeShortcut(enabled: homeEnabled, confirmation: homeConfirmation),
         ],
       );
}
