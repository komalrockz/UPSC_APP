import '../widgets/study_app_bar.dart';
import '../widgets/pinned_study_list.dart';
import '../core/utils/natural_sort.dart';

import 'package:flutter/material.dart';

import '../models/session.dart';
import '../models/question.dart';
import 'practice_screen.dart';
import '../widgets/learning_grid.dart';
import '../widgets/study_topic_list.dart';
import '../widgets/loading_skeleton.dart';

const polityTopics = <String>[
  "Introduction",
  "Making of the Constitution",
  "Salient Features of the Constitution",
  "Preamble",
  "Union and its Territory",
  "Citizenship",
  "Fundamental Rights",
  "Directive Principles of State Policy",
  "Fundamental Duties",
  "Union Executive",
  "President",
  "Vice President",
  "Prime Minister",
  "Union Council of Ministers",
  "Attorney General of India",
  "Parliament",
  "Supreme Court",
  "Comptroller and Auditor General",
  "Governor",
  "Chief Minister",
  "State Council of Ministers",
  "Advocate General of the State",
  "State Legislature",
  "High Court",
  "Subordinate Courts",
  "Union Territories",
  "Co-operative Societies",
  "Scheduled and Tribal Areas",
  "Centre–State Relations",
  "Finance, Property, Contracts and Suits",
  "Inter-State Relations",
  "Trade and Commerce within India",
  "Public Services",
  "Union Public Service Commission",
  "State Public Service Commission",
  "Tribunals",
  "Election Commission",
  "Political Parties",
  "Official Language",
  "Emergency Provisions",
  "Part XIX: Miscellaneous",
  "Constitutional Amendments",
  "Temporary, Transitional and Special Provisions",
  "Jammu and Kashmir",
  "Short Title, Commencement, Authoritative Hindi Text and Repeals",
  "Schedules of the Constitution",
  "Order of Precedence",
  "Lokpal and Lokayukta",
  "Non-Constitutional (Statutory) Bodies",
];
String normalized(String s) => s.trim().toLowerCase();
String subjectKey(String s) =>
    const {
      'polity': 'indian polity',
      'indian politics': 'indian polity',
      'environment and ecology': 'environment',
    }.containsKey(normalized(s))
    ? const {
        'polity': 'indian polity',
        'indian politics': 'indian polity',
        'environment and ecology': 'environment',
      }[normalized(s)]!
    : normalized(s);

class AllQuestionsScreen extends StatelessWidget {
  final PracticeSession session;
  const AllQuestionsScreen({super.key, required this.session});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) => Scaffold(
      appBar: StudyAppBar(title: const Text('All Questions')),
      body: SafeArea(
        child: session.loading
            ? const LoadingSkeleton()
            : session.error != null
            ? LearningEmpty(
                message: 'Could not load questions. Check your connection and retry.',
                retry: session.load,
              )
            : SubjectList(
                subjects: session.subjects,
                onRefresh: session.load,
                onSelect: (subject) => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) =>
                    SyllabusTopicScreen(session: session, subject: subject)),
                ),
              ),
      ),
    ),
  );
}

class SyllabusTopicScreen extends StatefulWidget {
  final PracticeSession session;
  final String subject;
  const SyllabusTopicScreen({
    super.key,
    required this.session,
    required this.subject,
  });
  @override
  State<SyllabusTopicScreen> createState() => _SyllabusTopicScreenState();
}

class _SyllabusTopicScreenState extends State<SyllabusTopicScreen> {
  @override
  Widget build(BuildContext context) {
    final questions = widget.session.questions
        .where((q) => subjectKey(q.subject) == subjectKey(widget.subject))
        .toList();
    final attempted = widget.session.history
        .map((r) => r['question_id'])
        .toSet();
    final count = questions.where((q) => attempted.contains(q.id)).length;
    final ids = widget.session.subjectCatalog
        .where((r) => r['name'] == widget.subject)
        .map((r) => r['id'])
        .toSet();
    final topics = widget.session.topicCatalog
        .where((r) => ids.contains(r['subject_id']))
        .map((r) => r['name'] as String)
        .toList();
    final isPolity = subjectKey(widget.subject) == 'indian polity';
    int syllabusIndex(String name) =>
        polityTopics.indexWhere((t) => normalized(t) == normalized(name));
    topics.sort((a, b) {
      if (isPolity) {
        final ai = syllabusIndex(a), bi = syllabusIndex(b);
        if (ai >= 0 && bi >= 0) return ai.compareTo(bi);
        if (ai >= 0) return -1;
        if (bi >= 0) return 1;
      }
      return naturalCompare(a, b);
    });
    Future<void> open(String topic, List<Question> items) async {
      if (items.isEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => Scaffold(
              appBar: StudyAppBar(title: Text(topic)),
              body: const SafeArea(
                child: LearningEmpty(
                  message: 'No questions available for this topic yet.',
                ),
              ),
            ),
          ),
        );
        return;
      }
      for (final q in items) {
        widget.session.answers.remove(q.id);
      }
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PracticeScreen(
            items: items,
            session: widget.session,
            topicMode: true,
            topicTitle: topic,
          ),
        ),
      );
      if (mounted) setState(() {});
    }

    return Scaffold(
      appBar: StudyAppBar(title: Text(widget.subject)),
      body: SafeArea(
        child: PinnedStudyList(
          onRefresh: () async {
            await widget.session.load();
            if (mounted) setState(() {});
          },
          pinThreshold: double.infinity,
          header: const [],
          children: [
            StudyProgressOverview(attempted: count, total: questions.length),
            const SizedBox(height: 22),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: Text('Topics', style: Theme.of(context).textTheme.titleLarge)),
                Text('${topics.length} topics', style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                )),
              ],
            ),
            const SizedBox(height: 12),
            if (topics.isEmpty && !questions.any((q) => q.topic.isEmpty))
              const LearningEmpty(message: 'No topics available.'),
            StudyTopicGroup(rows: [
              for (final topic in topics)
                Builder(builder: (context) {
                  final items = questions.where(
                    (q) => normalized(q.topic) == normalized(topic),
                  ).toList();
                  return StudyTopicRow(
                    title: topic,
                    total: items.length,
                    attempted: items.where((q) => attempted.contains(q.id)).length,
                    onTap: () => open(topic, items),
                  );
                }),
              if (questions.any((q) => q.topic.isEmpty))
                Builder(builder: (context) {
                  final items = questions.where((q) => q.topic.isEmpty).toList();
                  return StudyTopicRow(
                    title: 'Uncategorized questions',
                    total: items.length,
                    attempted: items.where((q) => attempted.contains(q.id)).length,
                    onTap: () => open('Uncategorized questions', items),
                  );
                }),
            ]),
          ],
        ),
      ),
    );
  }
}
