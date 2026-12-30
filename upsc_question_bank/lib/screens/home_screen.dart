import '../widgets/study_app_bar.dart';

import 'package:flutter/material.dart';

import '../models/session.dart';
import '../models/dashboard_sections.dart';
import '../widgets/dashboard_tile.dart';
import '../core/design/responsive_layout.dart';
import '../widgets/responsive_banner.dart';
import 'all_questions_screen.dart';
import 'year_subject_screen.dart';
import 'pdf_library_screen.dart';
import 'combined_screen.dart';
import 'question_papers_screen.dart';
import 'rajyaseva_screen.dart';
import 'daily_test_screen.dart';
import 'subscription_screen.dart';

void openUiPreview(BuildContext context, String title) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: StudyAppBar(title: Text(title)),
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
    const fallbackLabels = [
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
    const sectionKeys = dashboardSectionKeys;
    final visibleIndices = session.dashboardSections.visibleKeys
        .map(sectionKeys.indexOf)
        .where((index) => index >= 0)
        .toList();
    final labels = [
      for (final i in visibleIndices)
        session.displayTitles.section(sectionKeys[i], fallbackLabels[i]),
    ];
    void open(int i) {
      if (i == 0) {
        session.ensureLoaded();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AllQuestionsScreen(session: session),
          ),
        );
      } else if (i == 1) {
        session.ensureLoaded();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => YearSubjectScreen(session: session),
          ),
        );
      } else if (i == 2 || i == 3) {
        session.ensureLoaded();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CombinedScreen(session: session, mains: i == 3),
          ),
        );
      } else if (i == 4) {
        session.ensureLoaded();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => QuestionPapersScreen(session: session),
          ),
        );
      } else if (i == 5) {
        session.ensureLoaded();
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RajyasevaScreen(session: session)),
        );
      } else if (i == 6) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DailyTestScreen(session: session)),
        );
      } else if (i == 7) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PdfLibraryScreen(
              userId: session.userId,
              screenTitle: session.displayTitles.section(
                'study_material',
                'Study Material',
              ),
            ),
          ),
        );
      } else {
        openUiPreview(
          context,
          session.displayTitles.section(sectionKeys[i], entries[i].$1),
        );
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
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    layout.sideInset,
                    8,
                    layout.sideInset,
                    12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Explore your preparation',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Practice questions, take tests and revise at your pace.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (visibleIndices.isEmpty) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'No study sections are currently available. Pull down to refresh.',
                        ),
                      ],
                    ],
                  ),
                ),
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
                    final originalIndex = visibleIndices[i];
                    final entry = entries[originalIndex];
                    return DashboardTile(
                      title: labels[i],
                      icon: entry.$2,
                      accent: entry.$3,
                      onTap: () => open(originalIndex),
                    );
                  }, childCount: visibleIndices.length),
                ),
              ),
              if (!session.premium)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      layout.sideInset,
                      DashboardLayout.gap,
                      layout.sideInset,
                      DashboardLayout.gap,
                    ),
                    child: Material(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SubscriptionScreen(
                              userId: session.userId,
                              refreshContent: session.load,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Icon(
                                Icons.workspace_premium,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer,
                                size: 30,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      session.premium
                                          ? 'My Subscription'
                                          : session.subscriptionBannerTitle,
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onPrimaryContainer,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      session.premium
                                          ? 'View your membership and validity'
                                          : session.subscriptionBannerMessage,
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onPrimaryContainer,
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
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
