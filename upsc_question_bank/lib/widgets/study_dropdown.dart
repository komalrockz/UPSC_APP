import 'package:flutter/material.dart';

import '../core/utils/natural_sort.dart';

/// Controlled, width-safe filter. Long choices wrap in the menu, while the
/// selected value remains one line. Invalid/stale choices fall back to All.
class StudyDropdown extends StatelessWidget {
  final String label, value, allLabel;
  final Iterable<String> values;
  final ValueChanged<String> onChanged;
  const StudyDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.values,
    required this.onChanged,
    this.allLabel = 'All',
  });

  @override
  Widget build(BuildContext context) {
    final sorted = values.where((v) => v.isNotEmpty).toSet().toList();
    if (label == 'Year') {
      sorted.sort((a, b) => naturalCompare(b, a));
    } else if (label != 'Difficulty') {
      sorted.sort(naturalCompare);
    }
    final options = ['', ...sorted];
    final selected = options.contains(value) ? value : '';
    final menuLimit = MediaQuery.sizeOf(context).height * 0.60;
    return DropdownButtonFormField<String>(
      key: ValueKey((label, selected)),
      value: selected,
      isExpanded: true,
      itemHeight: null,
      menuMaxHeight: menuLimit,
      decoration: InputDecoration(
        labelText: label,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
      selectedItemBuilder: (context) => [
        for (final option in options)
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              option.isEmpty ? allLabel : option,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      items: [
        for (final option in options)
          DropdownMenuItem(
            value: option,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(option.isEmpty ? allLabel : option, softWrap: true),
            ),
          ),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
