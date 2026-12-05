import '../core/utils/natural_sort.dart';

import 'package:flutter/material.dart';

import '../models/session.dart';
import '../models/question.dart';
import 'practice_screen.dart';
import '../widgets/learning_grid.dart';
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
      appBar: AppBar(title: const Text('All Questions')),
      body: SafeArea(
        child: session.loading
            ? const LoadingSkeleton()
            : session.error != null
            ? LearningEmpty(
                message: 'Could not load questions. Check your connection and retry.',
                retry: session.load,
              )
            : RefreshIndicator(
                onRefresh: session.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      'Select subject',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    SubjectList(
                      subjects: session.subjects,
                      onSelect: (subject) => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SyllabusTopicScreen(
                            session: session,
                            subject: subject,
                          ),
                        ),
                      ),
                    ),
                  ],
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
  String query = '';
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
    final visible = topics
        .where((t) => normalized(t).contains(normalized(query)))
        .toList();
    Future<void> open(String topic, List<Question> items) async {
      if (items.isEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => Scaffold(
              appBar: AppBar(title: Text(topic)),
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
      appBar: AppBar(title: Text(widget.subject)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                onChanged: (v) => setState(() => query = v),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search topics',
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  await widget.session.load();
                  if (mounted) setState(() {});
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$count of ${questions.length} questions attempted',
                          ),
                          const SizedBox(height: 10),
                          LinearProgressIndicator(
                            value: questions.isEmpty
                                ? 0.0
                                : count / questions.length,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Select topic',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    if (visible.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No matching topics available.'),
                      ),
                    for (final topic in visible)
                      Builder(
                        builder: (context) {
                          final items = questions
                              .where(
                                (q) => normalized(q.topic) == normalized(topic),
                              )
                              .toList();
                          final i = syllabusIndex(topic);
                          return LearningRow(
                            leading: Text(
                              '${i >= 0 && isPolity
                                      ? (i < 39 ? i + 1 : i + 3)
                                      : isPolity
                                      ? 52 + topics.where((t) => syllabusIndex(t) < 0).toList().indexOf(topic)
                                      : topics.indexOf(topic) + 1}'
                                  .padLeft(2, '0'),
                            ),
                            title: topic,
                            subtitle:
                                '${items.length} questions · ${items.where((q) => attempted.contains(q.id)).length} attempted',
                            onTap: () => open(topic, items),
                          );
                        },
                      ),
                    if (query.isEmpty && questions.any((q) => q.topic.isEmpty))
                      LearningRow(
                        title: 'Uncategorized questions',
                        onTap: () => open(
                          'Uncategorized questions',
                          questions.where((q) => q.topic.isEmpty).toList(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
