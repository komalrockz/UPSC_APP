import 'package:flutter/material.dart';

import '../models/session.dart';
import '../widgets/dashboard_tile.dart';
import '../core/design/responsive_layout.dart';
import '../widgets/responsive_banner.dart';
import 'all_questions_screen.dart';
import 'year_subject_screen.dart';
import 'pdf_library_screen.dart';

void openUiPreview(BuildContext context, String title) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.design_services_outlined, size: 48),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'UI preview — this section will be connected in a later update.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class HomeScreen extends StatelessWidget {
  final PracticeSession session;
  const HomeScreen({super.key, required this.session});
  @override
  Widget build(BuildContext context) {
    final entries = [
      ('All Questions', Icons.menu_book_outlined, const Color(0xFFA5B4FC)),
      (
        'Year & Subject Wise',
        Icons.calendar_month_outlined,
        const Color(0xFF6EE7B7),
      ),
      ('Combined Prelims', Icons.assignment_outlined, const Color(0xFFFCD34D)),
      ('Combined Mains', Icons.layers_outlined, const Color(0xFFFDA4AF)),
      (
        'All Question Papers',
        Icons.description_outlined,
        const Color(0xFF7DD3FC),
      ),
      ('Rajyaseva', Icons.account_balance_outlined, const Color(0xFFD8B4FE)),
      ('Daily Test', Icons.timer_outlined, const Color(0xFFFDBA74)),
      ('Study Material', Icons.auto_stories_outlined, const Color(0xFF93C5FD)),
      ('Current Affairs', Icons.newspaper_outlined, const Color(0xFF5EEAD4)),
    ];
    const labels = [
      'All\nQuestions',
      'Year &\nSubject Wise',
      'Combined\nPrelims',
      'Combined\nMains',
      'All Question\nPapers',
      'Rajyaseva',
      'Daily\nTest',
      'Study\nMaterial',
      'Current\nAffairs',
    ];
    void open(int i) {
      if (i == 0) {
        session.load();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AllQuestionsScreen(session: session),
          ),
        );
      } else if (i == 1) {
        session.load();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => YearSubjectScreen(session: session),
          ),
        );
      } else if (i == 7) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PdfLibraryScreen(userId: session.userId),
          ),
        );
      } else {
        openUiPreview(context, entries[i].$1);
      }
    }

    return LayoutBuilder(
      builder: (context, viewport) {
        final layout = DashboardLayout.from(context, viewport.maxWidth, labels);
        return RefreshIndicator(
          onRefresh: session.load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  layout.sideInset,
                  8,
                  layout.sideInset,
                  12,
                ),
                sliver: const SliverToBoxAdapter(child: ResponsiveBanner()),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: layout.sideInset),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: layout.columns,
                    crossAxisSpacing: DashboardLayout.gap,
                    mainAxisSpacing: DashboardLayout.gap,
                    mainAxisExtent: layout.tileHeight,
                  ),
                  delegate: SliverChildBuilderDelegate((context, i) {
                    final entry = entries[i];
                    return DashboardTile(
                      title: labels[i],
                      icon: entry.$2,
                      accent: entry.$3,
                      onTap: () => open(i),
                    );
                  }, childCount: entries.length),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    layout.sideInset,
                    12,
                    layout.sideInset,
                    12,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Material(
                        color: const Color(0xFF5146CD),
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => openUiPreview(context, 'Subscriptions'),
                          child: const Padding(
                            padding: EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.workspace_premium,
                                  color: Color(0xFFFCD34D),
                                  size: 36,
                                ),
                                SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Subscribe Now',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 19,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'Unlock your full preparation potential',
                                        style: TextStyle(
                                          color: Color(0xFFE0E7FF),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.chevron_right, color: Colors.white),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
