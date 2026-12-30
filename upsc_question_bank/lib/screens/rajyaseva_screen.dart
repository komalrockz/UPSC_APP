import '../widgets/study_app_bar.dart';
import '../widgets/pinned_study_list.dart';
import 'package:flutter/material.dart';

import '../models/combined_syllabus.dart';
import '../models/question.dart';
import '../models/rajyaseva_catalog.dart';
import '../models/session.dart';
import '../services/combined_service.dart';
import '../widgets/learning_grid.dart';
import '../widgets/study_topic_list.dart';
import '../widgets/loading_skeleton.dart';
import 'all_questions_screen.dart' show polityTopics, normalized;
import 'practice_screen.dart';

class RajyasevaScreen extends StatefulWidget {
  final PracticeSession session;
  final RajyasevaStage? stage;
  final CombinedSubject? subject;
  final CombinedBranch? branch;
  final int? year;
  final CombinedMetadata? initialMetadata;
  const RajyasevaScreen({
    super.key, required this.session, this.stage, this.subject, this.branch,
    this.year, this.initialMetadata,
  });

  @override
  State<RajyasevaScreen> createState() => _RajyasevaScreenState();
}

class _RajyasevaScreenState extends State<RajyasevaScreen> {
  CombinedMetadata? metadata;
  bool loading = false, failed = false;

  @override
  void initState() {
    super.initState();
    metadata = widget.initialMetadata;
    if (widget.stage == RajyasevaStage.prelims && metadata == null) _load();
  }

  Future<void> _load({bool reloadSession = false}) async {
    if (loading) return;
    setState(() { loading = true; failed = false; });
    try {
      if (reloadSession) await widget.session.load();
      if (widget.stage == RajyasevaStage.prelims) {
        final data = await CombinedMetadata.load(widget.session);
        if (mounted) setState(() => metadata = data);
      }
    } catch (e, stack) {
      debugPrint('Rajyaseva catalogue load failed: $e');
      debugPrintStack(stackTrace: stack);
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  RajyasevaCatalog _catalog() => RajyasevaCatalog(
    questions: widget.session.questions,
    subjects: widget.session.subjectCatalog,
    topics: widget.session.topicCatalog,
    examCatalog: widget.session.examCatalog,
    topicRoutes: metadata?.topicRoutes ?? const {},
    premium: widget.session.premium,
  );

  void _open(RajyasevaStage stage, {CombinedSubject? subject, CombinedBranch? branch, int? year}) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => RajyasevaScreen(
        session: widget.session, stage: stage, subject: subject, branch: branch,
        year: year, initialMetadata: metadata,
      )));


  String _summary(List<Question> questions) {
    final attempted = widget.session.history.map((r) => r['question_id']).toSet();
    final count = questions.where((q) => attempted.contains(q.id)).length;
    return '${questions.length} questions · $count attempted';
  }

  String _prelimsSummary(List<Question> questions, RajyasevaCatalog catalog) {
    final demo = _demoCount(questions, catalog);
    return [_summary(questions), if (demo > 0) '$demo demo'].join(' · ');
  }

  int _demoCount(List<Question> questions, RajyasevaCatalog catalog) =>
      questions.where((q) => !catalog.occurrences(q, RajyasevaStage.prelims)
        .any((e) => !e.demo)).length;

  Future<void> _practice(List<Question> items, String title, RajyasevaCatalog catalog,
      RajyasevaStage stage, {String? examId}) async {
    if (items.isEmpty) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(
        appBar: StudyAppBar(title: Text(title)),
        body: const SafeArea(child: LearningEmpty(message: 'No accessible MCQs assigned here yet.')),
      )));
      return;
    }
    if (widget.session.busy) return;
    for (final q in items) {
      widget.session.answers.remove(q.id);
    }
    await Navigator.push(context, MaterialPageRoute(builder: (_) => PracticeScreen(
      items: items,
      session: widget.session,
      topicMode: true,
      topicTitle: title,
      questionLabels: {
        for (final q in items) q.id: catalog.sourceLabel(q, stage, examId: examId),
      },
    )));
  }

  void _paper(RajyasevaCatalog catalog, RajyasevaPaper paper) {
    final title = '${paper.exam.name} · ${paper.exam.year}';
    if (paper.written.isEmpty && paper.objective.isNotEmpty) {
      _practice(paper.objective, title, catalog, RajyasevaStage.mains, examId: paper.exam.id);
      return;
    }
    if (paper.objective.isEmpty && paper.written.isNotEmpty) {
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => RajyasevaWrittenScreen(paper: paper),
      ));
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(
      appBar: StudyAppBar(title: Text(title)),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
        Text(paper.subtitle),
        const SizedBox(height: 12),
        if (paper.objective.isEmpty && paper.written.isEmpty)
          const LearningEmpty(message: 'No accessible questions in this paper yet.'),
        if (paper.objective.isNotEmpty)
          LearningRow(
            leading: const Icon(Icons.quiz_outlined), title: 'Objective questions',
            subtitle: _summary(paper.objective),
            onTap: () => _practice(paper.objective, title, catalog,
              RajyasevaStage.mains, examId: paper.exam.id),
          ),
        if (paper.written.isNotEmpty)
          LearningRow(
            leading: const Icon(Icons.edit_note_outlined), title: 'Written prompts',
            subtitle: '${paper.written.length} prompts without answer options',
            onTap: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => RajyasevaWrittenScreen(paper: paper),
            )),
          ),
      ])),
    )));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final stage = widget.stage;
      final subject = widget.subject;
      final branch = widget.branch;
      final year = widget.year;
      final title = branch?.label ?? subject?.label ??
          (stage == RajyasevaStage.prelims ? 'Rajyaseva Prelims' :
            stage == RajyasevaStage.mains ? (year == null ? 'Rajyaseva Mains' : 'Rajyaseva Mains · $year') : 'Rajyaseva');
      final hasError = failed || widget.session.error != null ||
          (stage == RajyasevaStage.prelims && metadata == null);
      if (loading || widget.session.loading) {
        return Scaffold(appBar: StudyAppBar(title: Text(title)),
          body: const SafeArea(child: LoadingSkeleton()));
      }
      if (hasError) {
        return Scaffold(appBar: StudyAppBar(title: Text(title)),
          body: SafeArea(child: LearningEmpty(
            message: failed ? 'Could not load the Rajyaseva syllabus mappings. Check connection and V0104 SQL setup.' :
              'Could not load the question bank. Check your connection.',
            retry: () => _load(reloadSession: true),
          )));
      }
      final catalog = _catalog();
      final chooseBranch = subject != null && branch == null && subject.branches.isNotEmpty;
      return Scaffold(
        appBar: StudyAppBar(title: Text(title)),
        body: SafeArea(child: PinnedStudyList(
          onRefresh: () => _load(reloadSession: true),
          header: [
            Text(stage == null ? 'Select examination stage · परीक्षा निवडा' :
                stage == RajyasevaStage.mains ?
                  (year == null ? 'Select year · वर्ष निवडा' : 'Select paper · पेपर निवडा') :
                  subject == null ? 'Select subject · विषय निवडा' : chooseBranch ?
                    'Select subtopic · उपविषय निवडा' : 'Select topic',
                style: Theme.of(context).textTheme.titleLarge),

          ],
          children: [
              if (stage == null) ...[
                LearningRow(leading: const Icon(Icons.assignment_outlined), title: 'Prelims · पूर्व परीक्षा',
                  subtitle: 'Subject-wise practice', onTap: () => _open(RajyasevaStage.prelims)),
                LearningRow(leading: const Icon(Icons.layers_outlined), title: 'Mains · मुख्य परीक्षा',
                  subtitle: 'Year-wise question papers', onTap: () => _open(RajyasevaStage.mains)),
              ] else if (stage == RajyasevaStage.mains) ...[
                if (year == null)
                  for (final y in catalog.mainsYears)
                    LearningRow(leading: const Icon(Icons.calendar_month_outlined), title: '$y',
                      onTap: () => _open(RajyasevaStage.mains, year: y))
                else
                  ..._mainsRows(catalog, year),
              ] else ...[
                if (subject == null) ...[
                  if (catalog.prelimsQuestions.isEmpty)
                    const Text('No accessible Rajyaseva Prelims MCQs mapped yet.'),
                  if (catalog.unplaced > 0)
                    Text('${catalog.unplaced} questions need syllabus mapping.'),
                  if (rajyasevaSubjects.isEmpty)
                    const LearningEmpty(message: 'No subjects available.'),
                  for (final s in rajyasevaSubjects)
                      LearningRow(title: s.label, subtitle: _prelimsSummary(catalog.items(s), catalog),
                        leading: const Icon(Icons.menu_book_outlined),
                        onTap: () => _open(RajyasevaStage.prelims, subject: s)),
                ] else if (chooseBranch) ...[
                  for (final b in subject.branches) _branchRow(catalog, subject, b),
                  if (catalog.topicList(subject, unassignedBranch.key).isNotEmpty)
                    _branchRow(catalog, subject, unassignedBranch),
                ] else ...[
                  ..._topicRows(catalog, subject, branch?.key),
                ],
              ],
            ],
        )),
      );
    },
  );

  List<Widget> _mainsRows(RajyasevaCatalog catalog, int year) {
    final papers = catalog.mainsPapers(year);
    return [
      if (papers.isEmpty)
        const LearningEmpty(message: 'No Rajyaseva Mains papers mapped to this year yet.'),
      for (final paper in papers)
        LearningRow(
          leading: const Icon(Icons.description_outlined),
          title: paper.exam.name, subtitle: paper.subtitle,
          onTap: () => _paper(catalog, paper),
        ),
    ];
  }

  Widget _branchRow(RajyasevaCatalog catalog, CombinedSubject subject, CombinedBranch branch) =>
      LearningRow(
        leading: const Icon(Icons.folder_open_outlined), title: branch.label,
        subtitle: _prelimsSummary(catalog.items(subject, branch.key), catalog),
        onTap: () => _open(RajyasevaStage.prelims, subject: subject, branch: branch),
      );

  List<Widget> _topicRows(RajyasevaCatalog catalog, CombinedSubject subject, String? branch) {
    final all = catalog.topicList(subject, branch);
    final topics = all.toList();
    if (subject.key == polity.key) {
      int rank(CombinedTopic t) {
        final i = polityTopics.indexWhere((name) => normalized(name) == normalized(t.label));
        return i < 0 ? polityTopics.length + all.indexOf(t) : i;
      }
      topics.sort((a,b) => rank(a).compareTo(rank(b)));
    }
    final items = catalog.items(subject, branch);
    final attempted = widget.session.history.map((r) => r['question_id']).toSet();
    final count = items.where((q) => attempted.contains(q.id)).length;
    return [
      StudyProgressOverview(
        attempted: count, total: items.length,
        detail: _demoCount(items, catalog) > 0
          ? '${_demoCount(items, catalog)} demo questions' : null,
      ),
      const SizedBox(height: 16),
      if (branch == unassignedBranch.key)
        const Text('These topics need syllabus subtopic mapping.'),
      if (topics.isEmpty)
        const LearningEmpty(message: 'No topics configured yet.'),
      if (topics.isNotEmpty)
        StudyTopicGroup(rows: [
          for (final topic in topics)
            StudyTopicRow(
              title: topic.label,
              total: topic.questions.length,
              attempted: topic.questions.where((q) => attempted.contains(q.id)).length,
              demoCount: _demoCount(topic.questions, catalog),
              onTap: () => _practice(topic.questions, topic.label, catalog, RajyasevaStage.prelims),
            ),
        ]),
    ];
  }
}

/// Existing bank has no descriptive grading RPC. Show available prompts,
/// without fabricating a model answer, auto-grade or attempt record.
class RajyasevaWrittenScreen extends StatelessWidget {
  final RajyasevaPaper paper;
  const RajyasevaWrittenScreen({super.key, required this.paper});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: StudyAppBar(title: const Text('Written prompts')),
    body: SafeArea(child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('${paper.exam.name} · ${paper.exam.year}', style: Theme.of(context).textTheme.titleLarge),
        if (paper.exam.demo) const Text('Demo practice (not PYQ)'),
        const SizedBox(height: 8),
        const Text('These questions have no answer options. Use them for self-practice; model answers and written-answer evaluation are not configured.'),
        const SizedBox(height: 16),
        for (final (i,q) in paper.written.indexed)
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Question ${i+1} · ${q.subject}', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              SelectableText(q.prompt, style: Theme.of(context).textTheme.bodyLarge),
            ],
          ))),
      ],
    )),
  );
}
