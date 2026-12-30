import '../widgets/study_app_bar.dart';
import '../widgets/pinned_study_list.dart';
import 'package:flutter/material.dart';

import '../models/combined_syllabus.dart';
import '../models/question.dart';
import '../models/session.dart';
import '../services/combined_service.dart';
import '../widgets/learning_grid.dart';
import '../widgets/study_topic_list.dart';
import '../widgets/loading_skeleton.dart';
import 'practice_screen.dart';
import 'all_questions_screen.dart' show polityTopics, normalized;

class CombinedScreen extends StatefulWidget {
  final PracticeSession session;
  final bool mains;
  final CombinedStream? stream;
  final CombinedSubject? subject;
  final CombinedBranch? branch;
  final CombinedMetadata? initialMetadata;

  const CombinedScreen({
    super.key,
    required this.session,
    required this.mains,
    this.stream,
    this.subject,
    this.branch,
    this.initialMetadata,
  });

  @override
  State<CombinedScreen> createState() => _CombinedScreenState();
}

class _CombinedScreenState extends State<CombinedScreen> {
  CombinedMetadata? _metadata;
  bool _loading = false, _failed = false;

  CombinedStream? get _stream =>
      widget.stream ?? (widget.mains ? null : CombinedStream.prelims);

  @override
  void initState() {
    super.initState();
    _metadata = widget.initialMetadata;
    if (_metadata == null) _load();
  }

  Future<void> _load({bool refreshSession = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      if (refreshSession) await widget.session.load();
      final metadata = await CombinedMetadata.load(widget.session);
      if (mounted) setState(() => _metadata = metadata);
    } catch (error, stack) {
      debugPrint('Combined catalogue load failed: $error');
      debugPrintStack(stackTrace: stack);
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open({
    required CombinedStream stream,
    CombinedSubject? subject,
    CombinedBranch? branch,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CombinedScreen(
          session: widget.session,
          mains: widget.mains,
          stream: stream,
          subject: subject,
          branch: branch,
          initialMetadata: _metadata,
        ),
      ),
    );
    // Refresh membership after returning (e.g. after a child refresh).
    if (mounted) await _load();
  }

  Future<void> _practice(CombinedTopic topic, CombinedCatalog catalog, CombinedStream stream) async {
    if (topic.questions.isEmpty) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: StudyAppBar(title: Text(topic.label)),
            body: const SafeArea(
              child: LearningEmpty(message: 'No questions assigned to this topic for this paper yet.'),
            ),
          ),
        ),
      );
      return;
    }
    if (widget.session.busy) return;
    for (final q in topic.questions) {
      widget.session.answers.remove(q.id);
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PracticeScreen(
          items: topic.questions,
          session: widget.session,
          topicMode: true,
          topicTitle: topic.label,
          questionLabels: {
            for (final q in topic.questions) q.id: catalog.sourceLabel(q, stream),
          },
        ),
      ),
    );
  }

  String _summary(List<Question> questions, CombinedCatalog catalog, CombinedStream stream) {
    final attempted = widget.session.history.map((r) => r['question_id']).toSet();
    final count = questions.where((q) => attempted.contains(q.id)).length;
    final demo = _demoCount(questions, catalog, stream);
    return '${questions.length} questions · $count attempted${demo > 0 ? ' · $demo demo' : ''}';
  }

  int _demoCount(List<Question> questions, CombinedCatalog catalog, CombinedStream stream) =>
      questions.where((q) => !q.examinations.any(
        (e) => !e.demo && catalog.examStreams[e.id] == stream.key,
      )).length;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final stream = _stream;
      final subject = widget.subject;
      final branch = widget.branch;
      final title = branch?.label ?? subject?.label ??
          stream?.label ?? 'Combined Mains';
      final subtitle = branch != null
          ? '${stream!.label} · ${subject!.label}'
          : subject != null ? stream!.label : 'Combined (Group B & C)';
      final metadata = _metadata;
      if (_loading || widget.session.loading) {
        return Scaffold(
          appBar: StudyAppBar(title: Text(title)),
          body: const SafeArea(child: LoadingSkeleton()),
        );
      }
      if (_failed || widget.session.error != null || metadata == null) {
        return Scaffold(
          appBar: StudyAppBar(title: Text(title)),
          body: SafeArea(
            child: LearningEmpty(
              message: _failed
                  ? 'Could not load Combined catalogue. Check your connection and whether the Combined SQL migration has been applied.'
                  : 'Could not load questions. Check your connection and retry.',
              retry: () => _load(refreshSession: true),
            ),
          ),
        );
      }
      final catalog = metadata.catalog(widget.session);
      final chooseBranch = subject != null && subject.branches.isNotEmpty && branch == null;
      final unplaced = stream != null && subject == null
          ? catalog.unplacedItems(stream).length
          : 0;

      return Scaffold(
        appBar: StudyAppBar(title: Text(title)),
        body: SafeArea(
          child: PinnedStudyList(
                  onRefresh: () => _load(refreshSession: true),
                  header: [
                      Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 8),
                      Text(
                        stream == null ? 'Select paper' :
                        subject == null ? 'Select subject' :
                        chooseBranch ? 'Select subtopic' : 'Select topic',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),

                    ],
                    children: [
                      if (stream == null) ...[
                        _paper(catalog, CombinedStream.paper1, 'Paper 1', 'Marathi & English Grammar'),
                        _paper(catalog, CombinedStream.paper2, 'Paper 2', 'General subjects, RTI & RTS, Math & Reasoning'),
                      ] else if (subject == null) ...[
                        if (unplaced == 0 &&
                            !catalog.questions.any((q) => catalog.eligible(q, stream)))
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: Text('No questions assigned to this paper yet.'),
                          ),
                        if (unplaced > 0)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              '$unplaced questions in this paper need syllabus mapping.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        if (combinedSubjects(stream).isEmpty)
                          const LearningEmpty(message: 'No subjects available.'),
                        for (final s in combinedSubjects(stream))
                            LearningRow(
                              title: s.label,
                              subtitle: _summary(catalog.items(stream, s), catalog, stream),
                              leading: const Icon(Icons.menu_book_outlined),
                              onTap: () => _open(stream: stream, subject: s),
                            ),
                      ] else if (chooseBranch) ...[
                        for (final b in subject.branches)
                          _branchRow(catalog, stream, subject, b),
                        if (catalog.topicList(stream, subject, unassignedBranch.key).isNotEmpty)
                          _branchRow(catalog, stream, subject, unassignedBranch),
                      ] else ...[
                        ..._topicRows(catalog, stream, subject, branch?.key),
                      ],
                    ],
                ),
        ),
      );
    },
  );

  Widget _paper(CombinedCatalog catalog, CombinedStream stream, String title, String description) {
    final items = [
      for (final subject in combinedSubjects(stream)) ...catalog.items(stream, subject),
    ];
    return LearningRow(
      leading: const Icon(Icons.description_outlined),
      title: title,
      subtitle: '$description\n${_summary(items, catalog, stream)}',
      onTap: () => _open(stream: stream),
    );
  }

  Widget _branchRow(CombinedCatalog catalog, CombinedStream stream, CombinedSubject subject, CombinedBranch branch) =>
      LearningRow(
        leading: const Icon(Icons.folder_open_outlined),
        title: branch.label,
        subtitle: _summary(catalog.items(stream, subject, branch.key), catalog, stream),
        onTap: () => _open(stream: stream, subject: subject, branch: branch),
      );

  List<Widget> _topicRows(CombinedCatalog catalog, CombinedStream stream, CombinedSubject subject, String? branch) {
    final topics = catalog.topicList(stream, subject, branch);
    final visible = topics.toList();
    if (subject.key == polity.key) {
      int rank(CombinedTopic topic) {
        final index = polityTopics.indexWhere(
          (t) => normalized(t) == normalized(topic.label),
        );
        return index < 0 ? polityTopics.length + topics.indexOf(topic) : index;
      }
      visible.sort((a, b) => rank(a).compareTo(rank(b)));
    }
    final items = catalog.items(stream, subject, branch);
    final attempted = widget.session.history.map((r) => r['question_id']).toSet();
    final count = items.where((q) => attempted.contains(q.id)).length;
    return [
      StudyProgressOverview(
        attempted: count, total: items.length,
        detail: _demoCount(items, catalog, stream) > 0
          ? '${_demoCount(items, catalog, stream)} demo questions' : null,
      ),
      const SizedBox(height: 16),
      if (branch == unassignedBranch.key)
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text('These topics have not been assigned to a syllabus subtopic yet.'),
        ),
      if (visible.isEmpty)
        const LearningEmpty(message: 'No topics configured yet.'),
      if (visible.isNotEmpty)
        StudyTopicGroup(rows: [
          for (final topic in visible)
            StudyTopicRow(
              title: topic.label,
              total: topic.questions.length,
              attempted: topic.questions.where((q) => attempted.contains(q.id)).length,
              demoCount: _demoCount(topic.questions, catalog, stream),
              onTap: () => _practice(topic, catalog, stream),
            ),
        ]),
    ];
  }
}
