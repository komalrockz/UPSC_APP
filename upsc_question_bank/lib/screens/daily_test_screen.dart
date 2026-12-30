import '../widgets/study_app_bar.dart';
import '../widgets/daily_attempt_card.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'subscription_screen.dart';

import '../models/daily_test.dart';
import '../models/daily_test_attempt.dart';
import '../models/session.dart';
import '../services/daily_test_service.dart';
import 'paper_test_screen.dart';

class DailyTestScreen extends StatefulWidget {
  final PracticeSession session;
  const DailyTestScreen({super.key, required this.session});

  @override
  State<DailyTestScreen> createState() => _DailyTestScreenState();
}

class _DailyTestScreenState extends State<DailyTestScreen>
    with WidgetsBindingObserver {
  final service = DailyTestService();
  DailyCatalog? catalog;
  Timer? refreshTimer;
  bool loading = false, opening = false;
  String? error, historyError;
  List<DailyTestAttempt> attempts = [];
  bool historyLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(refresh());
    refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        unawaited(refresh(includeHistory: false));
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted &&
        ModalRoute.of(context)?.isCurrent == true) {
      unawaited(refresh());
    }
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> refresh({bool includeHistory = true}) async {
    if (!mounted || loading || opening) return;
    setState(() { loading = true; });
    try {
      final response = await service.catalog(widget.session);
      if (mounted) setState(() { catalog = response; error = null; });
    } catch (e) {
      debugPrint('Daily test catalogue error: $e');
      if (mounted) {
        setState(() {
        error = 'Could not load Daily Tests. Check your connection and daily test SQL setup.';
      });
      }
    } finally {
      if (includeHistory && mounted) {
        try {
          final rows = await service.history(widget.session);
          if (mounted) {
            setState(() {
            attempts = rows; historyLoaded = true; historyError = null;
          });
          }
        } catch (e) {
          debugPrint('Daily history load error: $e');
          if (mounted) {
            setState(() {
            historyError = 'Could not load test history. Check the V0108 SQL setup and refresh.';
          });
          }
        }
      }
      if (mounted) setState(() { loading = false; });
    }
  }

  Future<void> start(DailyTest test) async {
    if (opening || loading || !test.released || error != null || !historyLoaded || historyError != null) return;
    setState(() { opening = true; });
    try {
      final (fresh, paper) = await service.prepare(widget.session, test.id);
      if (!mounted) return;
      final yes = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(fresh.title),
          content: Text('${fresh.subject}\n${paper.questions.length} questions · ${fresh.durationMinutes} minutes\n\n'
            'Choose or change answers until you submit. The test automatically submits when time runs out. '
            'Results and explanations are available after submission.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Start Test')),
          ],
        ),
      );
      if (!mounted || yes != true) return;
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) =>
        PaperTestScreen(
          session: widget.session, paper: paper,
          duration: Duration(minutes: fresh.durationMinutes),
          titleOverride: fresh.displayTitle,
          onCompleted: (run) => service.saveAttempt(widget.session, fresh, run),
          resultActionBuilder: (_, run) => _DailyPdfButton(
            session: widget.session, test: fresh, service: service),
        )));
    } catch (e) {
      debugPrint('Daily test start error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e is StateError ? e.message.toString() :
          'Could not open this test. Please retry.'),
      ));
      }
    } finally {
      if (mounted) {
        setState(() { opening = false; });
        unawaited(refresh());
      }
    }
  }

  Widget testCard(DailyTest test) {
    final count = attempts.where((a) => a.test.id == test.id).length;
    final locked = test.premium && !widget.session.premium;
    final label = !test.released ? 'Unlocks at 10 AM IST' : locked ? 'View Premium access' : count > 0 ? 'Re-attempt Test' : 'Start Test';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(locked ? Icons.lock_outline : Icons.assignment_outlined,
                color: Theme.of(context).colorScheme.primary, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(test.title, style: Theme.of(context).textTheme.titleMedium)),
            if (test.premium) ...[const SizedBox(width: 8), const Icon(Icons.workspace_premium_outlined, size: 20)],
          ]),
          const SizedBox(height: 8),
          Text('${test.date} · ${test.subject}', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text('${test.demo ? "Demo (1–25 MCQs)" : "25 MCQs"} · ${test.durationMinutes} min'
            '${test.premium ? " · Premium" : ""}'),
          if (count > 0) ...[
            const SizedBox(height: 8),
            Text('Completed · $count attempt${count == 1 ? '' : 's'}'),
          ],
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: test.released && !opening && !loading && error == null && historyLoaded && historyError == null ? () async {
              if (locked) {
                await Navigator.of(context).push(MaterialPageRoute(builder: (_) =>
                  SubscriptionScreen(userId: widget.session.userId, refreshContent: widget.session.load)));
                if (mounted) await refresh();
              } else {
                await start(test);
              }
            } : null,
            icon: Icon(test.released && !locked ? Icons.play_arrow : Icons.lock_outline),
            label: Text(label),
          )),
        ]),
      ),
    );
  }

  Widget attemptCard(DailyTestAttempt attempt) => DailyAttemptCard(
    attempt: attempt,
    onReview: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) =>
      _DailyAttemptReview(attempt: attempt, session: widget.session, service: service))),
  );

  Widget historyList() {
    final sorted = [...attempts]
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView.builder(
        key: const PageStorageKey('daily-test-results'),
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: sorted.length + 1,
        itemBuilder: (context, index) {
          if (index > 0) return attemptCard(sorted[index - 1]);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('My Test History', style: Theme.of(context).textTheme.titleLarge),
              if (historyLoaded) Text('${sorted.length} completed attempt${sorted.length == 1 ? '' : 's'}'),
              const SizedBox(height: 12),
              if (loading) const LinearProgressIndicator(),
              if (historyError != null) ...[
                Text(historyError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                TextButton(onPressed: loading ? null : refresh, child: const Text('Retry')),
              ],
              if (historyLoaded && sorted.isEmpty && historyError == null)
                const Card(child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(children: [
                    Icon(Icons.fact_check_outlined, size: 36),
                    SizedBox(height: 12),
                    Text('No completed tests yet', textAlign: TextAlign.center),
                    SizedBox(height: 6),
                    Text('Submit a test to see your result here.', textAlign: TextAlign.center),
                  ]),
                )),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = catalog;
    final today = data == null ? <DailyTest>[] : data.tests.where((t) => t.date == data.today).toList();
    final upcoming = data == null ? <DailyTest>[] : data.tests.where((t) => t.date.compareTo(data.today) > 0).toList();
    final past = data == null ? <DailyTest>[] : data.tests.where((t) => t.date.compareTo(data.today) < 0).toList();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
      appBar: StudyAppBar(title: const Text('Daily Test'), actions: [
        IconButton(onPressed: loading || opening ? null : refresh,
          tooltip: 'Refresh', icon: const Icon(Icons.refresh)),
      ]),
      body: SafeArea(
        child: Column(children: [
          const TabBar(tabs: [
            Tab(text: 'Tests'),
            Tab(text: 'My Results'),
          ]),
          Expanded(child: TabBarView(children: [
            RefreshIndicator(
                    onRefresh: refresh,
                    child: ListView(
                      key: const PageStorageKey('daily-test-catalogue'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: [
                        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Icon(Icons.timer_outlined, color: Theme.of(context).colorScheme.primary, size: 24),
                              const SizedBox(width: 10),
                              Expanded(child: Text('Daily subject practice', style: Theme.of(context).textTheme.titleLarge)),
                            ]),
                            const SizedBox(height: 4),
                            const Text('25 questions · New test releases at 10 AM IST'),
                            if (data != null) Text('Today (IST): ${data.today}'),
                          ],
                        ))),
                        if (loading || opening) const LinearProgressIndicator(),
                        if (error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
                        if (data != null) ...[
                          const SizedBox(height: 16),
                          Text("Today's Test", style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          if (today.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text('No test scheduled for today yet.')),
                          ...today.map(testCard),
                          if (upcoming.isNotEmpty) ...[
                            Text('Upcoming Tests', style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 8),
                            ...upcoming.reversed.map(testCard),
                          ],
                        ],
                        if (historyError != null) Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(historyError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        ),
                        if (data != null) ...[
                          const SizedBox(height: 12),
                          Text('Previous Scheduled Tests', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          if (past.isEmpty) const Text('No previous tests available.'),
                          ...past.map(testCard),
                        ],
                      ],
                    ),
                  ),
            historyList(),
          ])),
        ]),
      ),
      ),
    );
  }
}

class _DailyAttemptReview extends StatelessWidget {
  final DailyTestAttempt attempt;
  final PracticeSession session;
  final DailyTestService service;
  const _DailyAttemptReview({required this.attempt, required this.session, required this.service});

  @override
  Widget build(BuildContext context) {
    final run = attempt.run;
    return Scaffold(
      appBar: StudyAppBar(title: const Text('Past Test Result')),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
        DailyAttemptCard(attempt: attempt),
        const SizedBox(height: 4),
        FilledButton.icon(onPressed: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => PaperAnswerSheet(run: run))),
          icon: const Icon(Icons.fact_check_outlined), label: const Text('Review Answer Sheet')),
        const SizedBox(height: 12),
        _DailyPdfButton(session: session, test: attempt.test, service: service),
      ])),
    );
  }
}

class _DailyPdfButton extends StatefulWidget {
  final PracticeSession session;
  final DailyTest test;
  final DailyTestService service;
  const _DailyPdfButton({required this.session, required this.test, required this.service});

  @override
  State<_DailyPdfButton> createState() => _DailyPdfButtonState();
}

class _DailyPdfButtonState extends State<_DailyPdfButton> {
  bool busy = false;

  Future<void> download() async {
    setState(() { busy = true; });
    try {
      await widget.service.download(widget.session, widget.test);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Download link opened in browser.')));
      }
    } catch (e) {
      debugPrint('Daily PDF error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PDF unavailable. Check your connection or subscription.')));
      }
    } finally {
      if (mounted) setState(() { busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: busy ? null : download,
      icon: const Icon(Icons.download_outlined),
      label: Text(busy ? 'Opening PDF…' : 'Download Test PDF'),
    ),
  );
}
