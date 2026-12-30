/// Order and visibility are independent of translated titles and route IDs.
const dashboardSectionKeys = <String>[
  'all_questions','year_subject','combined_prelims','combined_mains',
  'question_papers','rajyaseva','daily_test','study_material','current_affairs',
];

class DashboardSections {
  final Map<String,int> _order;
  final Map<String,bool> _visible;
  const DashboardSections.defaults() : _order=const {},_visible=const {};
  DashboardSections.fromRows(Iterable<Map<String,dynamic>> rows)
    : _order=Map.unmodifiable({
        for(final row in rows)
          if(dashboardSectionKeys.contains(row['section_key']) &&
              row['sort_order'] is int && row['is_visible'] is bool)
            row['section_key'] as String: row['sort_order'] as int,
      }),
      _visible=Map.unmodifiable({
        for(final row in rows)
          if(dashboardSectionKeys.contains(row['section_key']) &&
              row['sort_order'] is int && row['is_visible'] is bool)
            row['section_key'] as String: row['is_visible'] as bool,
      });

  List<String> get visibleKeys {
    final keys=dashboardSectionKeys.where((key)=>_visible[key]??true).toList();
    keys.sort((a,b){
      final ai=dashboardSectionKeys.indexOf(a),bi=dashboardSectionKeys.indexOf(b);
      final order=(_order[a]??ai).compareTo(_order[b]??bi);
      return order==0?ai.compareTo(bi):order;
    });
    // A corrupt or manually edited all-hidden layout must not strand students.
    return keys.isEmpty?List.of(dashboardSectionKeys):keys;
  }
}
