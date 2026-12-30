import 'package:flutter/material.dart';

/// Consistent, non-stretching scroll on Android, iOS and desktop. Explicit
/// AlwaysScrollableScrollPhysics on refreshable lists still enables refresh.
class StudyScrollBehavior extends MaterialScrollBehavior {
  const StudyScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context, Widget child, ScrollableDetails details,
  ) => child;
}
