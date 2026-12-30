import 'package:flutter/material.dart';

/// Keep controls visible while content scrolls. On a short viewport
/// (landscape, keyboard, or large text), allow controls to scroll as well.
class PinnedStudyList extends StatefulWidget {
  final List<Widget> header, children, footer;
  final Future<void> Function()? onRefresh;
  final EdgeInsets padding;
  final double pinThreshold;
  final Key? contentKey;
  const PinnedStudyList({
    super.key,
    required this.header,
    required this.children,
    this.footer = const [],
    this.onRefresh,
    this.padding = const EdgeInsets.all(16),
    this.pinThreshold = 340,
    this.contentKey,
  });

  @override
  State<PinnedStudyList> createState() => _PinnedStudyListState();
}

class _PinnedStudyListState extends State<PinnedStudyList> {
  // Preserve search fields/focus when the keyboard changes the viewport
  // and the header moves between the fixed region and the scrolling list.
  final headerKey = GlobalKey();

  @override
  Widget build(BuildContext context) => Center(child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 760),
    child: LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final pin = constraints.maxHeight >= widget.pinThreshold * scale.clamp(1.0, 3.0) && scale <= 1.5;
      final header = Column(
        key: headerKey,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: widget.header,
      );
      Widget list(List<Widget> items) {
        final scroll = ListView(
          key: widget.contentKey,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: widget.padding,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: items,
        );
        return widget.onRefresh == null ? scroll :
          RefreshIndicator(onRefresh: widget.onRefresh!, child: scroll);
      }
      if (!pin) return list([header, ...widget.children, ...widget.footer]);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: widget.padding.copyWith(bottom: 0), child: header),
          Expanded(child: list(widget.children)),
          if (widget.footer.isNotEmpty)
            Padding(padding: widget.padding.copyWith(top: 0), child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: widget.footer,
            )),
        ],
      );
    },
  )));
}
