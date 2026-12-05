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
import 'models/session.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/category_screen.dart';
import 'screens/progress_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/resource_preview_screen.dart';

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
  late bool dark;
  late final StreamSubscription<AuthState> authSubscription;
  @override
  void initState() {
    super.initState();
    dark = widget.prefs.getBool('dark_theme') ?? true;
    router = GoRouter(
      initialLocation: '/',
      redirect: (context, state) {
        final signedIn = SupabaseService.client.auth.currentSession != null;
        if (!signedIn && state.matchedLocation != '/login') return '/login';
        if (signedIn && state.matchedLocation == '/login') return '/';
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => const AuthScreen(),
        ),
        GoRoute(
          path: '/',
          builder: (context, state) {
            final user = SupabaseService.client.auth.currentUser;
            return user == null
                ? const AuthScreen()
                : AppShell(
                    key: ValueKey(user.id),
                    userId: user.id,
                    dark: dark,
                    onTheme: (value) {
                      setState(() => dark = value);
                      router.refresh();
                      unawaited(widget.prefs.setBool('dark_theme', value));
                    },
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

  @override
  void dispose() {
    authSubscription.cancel();
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(authProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'MPSC PYQ Mantra',
      theme: appTheme,
      darkTheme: darkAppTheme,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      routerConfig: router,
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
  @override
  void initState() {
    super.initState();
    session = PracticeSession(widget.userId);
    session.load();
  }

  @override
  void dispose() {
    session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) => Scaffold(
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              UserAccountsDrawerHeader(
                accountName: const Text('Student Profile'),
                accountEmail: Text(
                  SupabaseService.client.auth.currentUser?.email ?? '',
                ),
                currentAccountPicture: const CircleAvatar(
                  child: Icon(Icons.person_outline),
                ),
              ),
              for (final item in [
                ('Home', Icons.home_outlined),
                ('Subscriptions', Icons.workspace_premium_outlined),
                ('Profile', Icons.person_outline),
                ('App Settings', Icons.settings_outlined),
                ('Free Material', Icons.menu_book_outlined),
                ('Practice', Icons.layers_outlined),
                ('Bookmarks', Icons.bookmark_outline),
                ('Revise Mistakes', Icons.refresh),
                ('Share App', Icons.share_outlined),
                ('Chat', Icons.chat_bubble_outline),
                ('Rate App', Icons.star_outline),
                ('Telegram', Icons.send_outlined),
                ('Instagram', Icons.camera_alt_outlined),
              ])
                ListTile(
                  leading: Icon(item.$2),
                  title: Text(item.$1),
                  onTap: () {
                    Navigator.pop(context);
                    if (item.$1 == 'Home') {
                      setState(() => index = 0);
                    } else if (item.$1 == 'Profile' ||
                        item.$1 == 'App Settings') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: Text(item.$1)),
                            body: ProfileScreen(
                              session: session,
                              dark: widget.dark,
                              onTheme: widget.onTheme,
                            ),
                          ),
                        ),
                      );
                    } else if (item.$1 == 'Practice' ||
                        item.$1 == 'Bookmarks' ||
                        item.$1 == 'Revise Mistakes') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => item.$1 == 'Practice'
                              ? Scaffold(
                                  appBar: AppBar(title: const Text('Practice')),
                                  body: _PracticeHub(session: session),
                                )
                              : LibraryScreen(
                                  session: session,
                                  mode: item.$1 == 'Bookmarks'
                                      ? 'Bookmarks'
                                      : 'Incorrect questions',
                                ),
                        ),
                      );
                    } else {
                      openUiPreview(context, item.$1);
                    }
                  },
                ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        title: Text(
          ['MPSC PYQ Mantra', 'Downloads', 'Syllabus', 'Progress'][index],
        ),
        actions: [
          IconButton(
            tooltip: 'My profile',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('My profile')),
                  body: ProfileScreen(
                    session: session,
                    dark: widget.dark,
                    onTheme: widget.onTheme,
                  ),
                ),
              ),
            ),
            icon: const CircleAvatar(
              radius: 17,
              child: Icon(Icons.person_outline, size: 20),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: index,
          children: [
            HomeScreen(session: session),
            const ResourcePreviewScreen(downloads: true),
            const ResourcePreviewScreen(downloads: false),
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
      bottomNavigationBar: _BottomNav(
        index: index,
        onSelect: (i) => setState(() => index = i),
      ),
    ),
  );
}

class _PracticeHub extends StatelessWidget {
  final PracticeSession session;
  const _PracticeHub({required this.session});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(
        'Choose your practice',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 16),
      for (final item in [
        'All questions',
        'Subject wise',
        'Year wise',
        'Bookmarks',
        'Incorrect questions',
        'Attempt history',
      ])
        Card(
          child: ListTile(
            leading: const Icon(Icons.auto_stories_outlined),
            title: Text(item),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => item == 'Subject wise' || item == 'Year wise'
                    ? CategoryScreen(
                        byYear: item == 'Year wise',
                        session: session,
                      )
                    : LibraryScreen(session: session, mode: item),
              ),
            ),
          ),
        ),
    ],
  );
}

class _BottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  const _BottomNav({required this.index, required this.onSelect});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final background = dark ? const Color(0xFF0B101B) : const Color(0xFFE8EDF7);
    final active = dark ? const Color(0xFFA5B4FC) : theme.colorScheme.primary;
    return Material(
      color: background,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: dark ? const Color(0xFF263145) : const Color(0xFFDCE2EC),
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              for (final (i, item) in [
                (Icons.home_outlined, 'Home'),
                (Icons.download_outlined, 'Downloads'),
                (Icons.book_outlined, 'Syllabus'),
                (Icons.bar_chart_outlined, 'Progress'),
              ].indexed)
                Expanded(
                  child: Semantics(
                    selected: index == i,
                    button: true,
                    child: InkWell(
                      onTap: () => onSelect(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 2,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              item.$1,
                              size: 24,
                              color: index == i
                                  ? active
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: index == i
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: index == i
                                    ? active
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 20,
                              height: 3,
                              decoration: BoxDecoration(
                                color: index == i ? active : Colors.transparent,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
