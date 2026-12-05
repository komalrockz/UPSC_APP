import '../core/utils/natural_sort.dart';

import 'package:flutter/material.dart';

import '../models/session.dart';
import 'practice_screen.dart';

class CategoryScreen extends StatelessWidget {
  final bool byYear;
  final PracticeSession session;
  const CategoryScreen({
    super.key,
    required this.byYear,
    required this.session,
  });
  @override
  Widget build(BuildContext context) {
    final labels = byYear
        ? (session.questions
              .where((q) => q.year != null)
              .map((q) => q.year.toString())
              .toSet()
              .toList()
            ..sort((a, b) => naturalCompare(b, a)))
        : session.subjects;
    return Scaffold(
      appBar: AppBar(title: Text(byYear ? 'Exam years' : 'Subjects')),
      body: labels.isEmpty
          ? const Center(child: Text('No dated questions yet'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: labels
                  .map(
                    (label) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.auto_stories_outlined),
                        title: Text(label),
                        subtitle: Text(
                          '${session.questions.where((q) => (byYear ? q.year.toString() : q.subject) == label).length} questions',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          if (byYear) {
                            final items = session.questions
                                .where((q) => q.year.toString() == label)
                                .toList();
                            for (final q in items) {
                              session.answers.remove(q.id);
                            }
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PracticeScreen(
                                  items: items,
                                  session: session,
                                ),
                              ),
                            );
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => _TopicScreen(
                                  session: session,
                                  subject: label,
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

class _TopicScreen extends StatelessWidget {
  final PracticeSession session;
  final String subject;
  const _TopicScreen({required this.session, required this.subject});
  @override
  Widget build(BuildContext context) {
    final questions = session.questions
        .where((q) => q.subject == subject)
        .toList();
    final topics =
        questions
            .map((q) => q.topic)
            .where((t) => t.isNotEmpty)
            .toSet()
            .toList()
          ..sort(naturalCompare);
    return Scaffold(
      appBar: AppBar(title: Text(subject)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Choose a topic',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          for (final topic in ['', ...topics])
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(topic.isEmpty ? 'All topics' : topic),
                subtitle: Text(
                  '${questions.where((q) => topic.isEmpty || q.topic == topic).length} questions',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  final items = questions
                      .where((q) => topic.isEmpty || q.topic == topic)
                      .toList();
                  for (final q in items) {
                    session.answers.remove(q.id);
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          PracticeScreen(items: items, session: session),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
