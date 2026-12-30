class DisplayTitles {
  final Map<String, String> _titles;

  const DisplayTitles.empty() : _titles = const <String, String>{};

  const DisplayTitles._(this._titles);

  factory DisplayTitles.fromRows(Iterable<Map<String, dynamic>> rows) {
    final titles = <String, String>{};

    for (final row in rows) {
      final kind = row['kind']?.toString().trim();
      final itemKey = row['item_key']?.toString().trim();
      final title = row['title']?.toString().trim();

      if (kind == null ||
          kind.isEmpty ||
          itemKey == null ||
          itemKey.isEmpty ||
          title == null ||
          title.isEmpty) {
        continue;
      }

      titles['$kind:$itemKey'] = title;
    }

    return DisplayTitles._(Map<String, String>.unmodifiable(titles));
  }

  String label(String kind, String? itemKey, String fallback) {
    if (itemKey == null || itemKey.trim().isEmpty) {
      return fallback;
    }

    return _titles['${kind.trim()}:${itemKey.trim()}'] ?? fallback;
  }

  String section(String sectionKey, String fallback) {
    return label('section', sectionKey, fallback);
  }
}
