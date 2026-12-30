import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import 'screens/library_screen.dart';
import 'widgets/loading_skeleton.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, AuthState;

import 'config/supabase_config.dart';
import 'services/supabase_service.dart';
import 'theme/app_theme.dart';
import 'core/design/app_scroll_behavior.dart';
import 'core/design/theme_preference.dart';
import 'widgets/study_app_bar.dart';
import 'models/session.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/subscription_screen.dart';
import 'screens/all_questions_screen.dart';
import 'screens/year_subject_screen.dart';
import 'screens/pdf_library_screen.dart';
import 'screens/daily_test_screen.dart';
import 'screens/question_papers_screen.dart';
import 'widgets/learning_grid.dart';
import 'widgets/study_navigation.dart';
import 'screens/progress_screen.dart';
import 'screens/profile_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SupabaseConfig.validate();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.publishableKey,
  );
  final prefs = await SharedPreferences.getInstance();
  runApp(ProviderScope(child: UPSCApp(prefs: prefs)));
}

final authProvider = StreamProvider<AuthState>(
  (ref) => SupabaseService.client.auth.onAuthStateChange,
);

class UPSCApp extends ConsumerStatefulWidget {
  final SharedPreferences prefs;
  const UPSCApp({super.key, required this.prefs});
  @override
  ConsumerState<UPSCApp> createState() => _UPSCAppState();
}

class _UPSCAppState extends ConsumerState<UPSCApp> {
  late final GoRouter router;
  late final ThemePreference themePreference;
  bool _authOperationInProgress = false;
  late final StreamSubscription<AuthState> authSubscription;
  @override
  void initState() {
    super.initState();
    themePreference = ThemePreference(widget.prefs);
    router = GoRouter(
      initialLocation: '/',
      redirect: (context, state) {
        // Hold the auth route during signup/verification so an unexpected
        // auto-confirmed session cannot prematurely redirect to the dashboard.
        if (_authOperationInProgress) {
          return state.matchedLocation == '/login' ? null : '/login';
        }
        final signedIn = SupabaseService.client.auth.currentSession != null;
        if (!signedIn && state.matchedLocation != '/login') return '/login';
        if (signedIn && state.matchedLocation == '/login') return '/';
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => AuthScreen(
            onAuthBusy: _authBusy,
            onThemeChanged: themePreference.select,
          ),
        ),
        GoRoute(
          path: '/',
          builder: (context, state) {
            final user = SupabaseService.client.auth.currentUser;
            return user == null
                ? AuthScreen(
                    onAuthBusy: _authBusy,
                    onThemeChanged: themePreference.select,
                  )
                : AppShell(
                    key: ValueKey(user.id),
                    userId: user.id,
                    dark: themePreference.value,
                    onTheme: themePreference.select,
                  );
          },
        ),
      ],
    );
    authSubscription = SupabaseService.client.auth.onAuthStateChange.listen(
      (_) => router.refresh(),
      onError: (Object error) {
        debugPrint('Auth stream error');
      },
    );
  }

  void _authBusy(bool busy) {
    if (!mounted) return;
    _authOperationInProgress = busy;
    router.refresh();
  }

  @override
  void dispose() {
    authSubscription.cancel();
    themePreference.dispose();
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(authProvider);
    return ValueListenableBuilder<bool>(
      valueListenable: themePreference,
      builder: (context, dark, _) => MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'MPSC PYQ Mantra',
        theme: appTheme,
        darkTheme: darkAppTheme,
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        routerConfig: router,
        scrollBehavior: const StudyScrollBehavior(),
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  final String userId;
  final bool dark;
  final ValueChanged<bool> onTheme;
  const AppShell({
    super.key,
    required this.userId,
    required this.dark,
    required this.onTheme,
  });
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final PracticeSession session;
  int index = 0;
  final Set<int> _visitedTabs = {0};
  @override
  void initState() {
    super.initState();
    HomeNavigation.revision.addListener(_selectHome);
    session = PracticeSession(widget.userId);
    session.load();
  }

  void _selectHome() {
    if (mounted && index != 0) setState(() => index = 0);
  }

  @override
  void dispose() {
    HomeNavigation.revision.removeListener(_selectHome);
    session.dispose();
    super.dispose();
  }

  void _selectTab(int value) {
    setState(() {
      index = value;
      _visitedTabs.add(value);
    });
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: StudyAppBar(title: const Text('My profile')),
          body: ProfileScreen(
            session: session,
            dark: Theme.of(context).brightness == Brightness.dark,
            onTheme: widget.onTheme,
          ),
        ),
      ),
    );
  }

  void _openDestination(StudyDestination destination) {
    switch (destination) {
      case StudyDestination.home:
        _selectTab(0);
        break;
      case StudyDestination.practice:
        _selectTab(1);
        break;
      case StudyDestination.material:
        _selectTab(2);
        break;
      case StudyDestination.progress:
        _selectTab(3);
        break;
      case StudyDestination.dailyTests:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DailyTestScreen(session: session)),
        );
        break;
      case StudyDestination.bookmarks:
      case StudyDestination.mistakes:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LibraryScreen(
              session: session,
              mode: destination == StudyDestination.bookmarks
                  ? 'Bookmarks'
                  : 'Incorrect questions',
            ),
          ),
        );
        break;
      case StudyDestination.profile:
        _openProfile();
        break;
      case StudyDestination.subscription:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SubscriptionScreen(
              userId: session.userId,
              refreshContent: session.load,
            ),
          ),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) => Scaffold(
      drawer: StudyDrawer(
        email: SupabaseService.client.auth.currentUser?.email ?? '',
        premium: session.premium,
        membershipLoading: session.loading,
        dark: Theme.of(context).brightness == Brightness.dark,
        selectedTab: index,
        onDestination: _openDestination,
        onThemeChanged: widget.onTheme,
      ),
      appBar: AppBar(
        title: Text(
          [
            'MPSC PYQ Mantra',
            'Practice',
            session.displayTitles.section('study_material', 'Study Material'),
            'Progress',
          ][index],
        ),
        actions: [
          IconButton(
            tooltip: 'My profile',
            onPressed: _openProfile,
            icon: const CircleAvatar(
              radius: 17,
              child: Icon(Icons.person_outline, size: 20),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: index,
          children: [
            HomeScreen(session: session),
            _PracticeHub(session: session),
            if (_visitedTabs.contains(2))
              PdfLibraryScreen(
                userId: session.userId,
                embedded: true,
                screenTitle: session.displayTitles.section(
                  'study_material',
                  'Study Material',
                ),
              )
            else
              const SizedBox.shrink(),
            session.loading
                ? const LoadingSkeleton()
                : session.error != null
                ? Center(
                    child: FilledButton(
                      onPressed: session.load,
                      child: const Text('Retry'),
                    ),
                  )
                : ProgressScreen(session: session),
          ],
        ),
      ),
      bottomNavigationBar: StudyBottomNavigation(
        index: index,
        onSelect: _selectTab,
      ),
    ),
  );
}

class _PracticeHub extends StatelessWidget {
  final PracticeSession session;
  const _PracticeHub({required this.session});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    void open(Widget screen) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            LearningRow(
              leading: const Icon(Icons.quiz_outlined),
              title: 'All Questions',
              subtitle: 'Browse and practise available questions',
              onTap: () => open(LibraryScreen(session: session)),
            ),
            LearningRow(
              leading: const Icon(Icons.menu_book_outlined),
              title: 'Subject Wise',
              subtitle: 'Subject and topic-wise practice',
              onTap: () => open(AllQuestionsScreen(session: session)),
            ),
            LearningRow(
              leading: const Icon(Icons.calendar_month_outlined),
              title: 'Year & Subject Wise',
              subtitle: 'Browse previous-year questions',
              onTap: () => open(YearSubjectScreen(session: session)),
            ),
            LearningRow(
              leading: const Icon(Icons.assignment_outlined),
              title: 'Daily Test',
              subtitle: 'Scheduled tests and your results',
              onTap: () => open(DailyTestScreen(session: session)),
            ),
            LearningRow(
              leading: const Icon(Icons.description_outlined),
              title: 'Question Papers',
              subtitle: 'Timed paper practice',
              onTap: () => open(QuestionPapersScreen(session: session)),
            ),
            const SizedBox(height: 18),
            Text('Your library', style: theme.textTheme.titleLarge),
            const SizedBox(height: 10),
            LearningRow(
              leading: const Icon(Icons.bookmark_outline),
              title: 'Bookmarks',
              onTap: () =>
                  open(LibraryScreen(session: session, mode: 'Bookmarks')),
            ),
            LearningRow(
              leading: const Icon(Icons.refresh_rounded),
              title: 'Revise Mistakes',
              onTap: () => open(
                LibraryScreen(session: session, mode: 'Incorrect questions'),
              ),
            ),
            LearningRow(
              leading: const Icon(Icons.history),
              title: 'Attempt History',
              onTap: () => open(
                LibraryScreen(session: session, mode: 'Attempt history'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
