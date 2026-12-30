import '../widgets/study_app_bar.dart';
import '../widgets/pinned_study_list.dart';
import '../widgets/practice_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/question.dart';
import '../services/supabase_service.dart';
import '../models/session.dart';
import '../widgets/explanation_images.dart';

class PracticeScreen extends StatefulWidget {
  final List<Question> items;
  final PracticeSession session;
  final bool topicMode;
  final String? topicTitle;
  final Map<String, String> questionLabels;
  const PracticeScreen({
    super.key,
    required this.items,
    required this.session,
    this.topicMode = false,
    this.topicTitle,
    this.questionLabels = const {},
  });
  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  int index = 0;
  final picks = <String, int>{};
  final completed = <String, bool>{};
  bool submitting = false, finished = false;
  final revealed = <String>{};
  final skipped = <String>{};
  final explanationKey = GlobalKey();
  void toggleExplanation(String id) {
    setState(() {
      if (!revealed.add(id)) revealed.remove(id);
    });
    if (revealed.contains(id)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = explanationKey.currentContext;
        if (mounted && target != null) {
          Scrollable.ensureVisible(
            target,
            duration: const Duration(milliseconds: 250),
            alignment: 0.1,
          );
        }
      });
    }
  }

  void restart(List<Question> items) {
    for (final q in items) {
      widget.session.answers.remove(q.id);
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PracticeScreen(
          items: items,
          session: widget.session,
          topicMode: widget.topicMode,
          topicTitle: widget.topicTitle,
          questionLabels: widget.questionLabels,
        ),
      ),
    );
  }

  Future<void> perform(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request failed. Please retry.')),
        );
      }
    }
  }

  Future<void> submit(Question q, int choice) async {
    if (submitting || widget.session.busy) return;
    setState(() => submitting = true);
    try {
      await widget.session.answer(q, choice);
      final result = widget.session.answers[q.id];
      if (mounted && result != null) {
        setState(() => completed[q.id] = result.isCorrect);
        HapticFeedback.lightImpact();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not submit. Please retry.')),
        );
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  Future<void> reportQuestion(Question q) async {
    String draft = '';
    final message = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Report question'),
      content: TextField(onChanged: (value) => draft = value, maxLength: 500, maxLines: 4,
        decoration: const InputDecoration(hintText: 'Describe the incorrect answer, wording or explanation')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () { final value = draft.trim();
          if (value.isNotEmpty) Navigator.pop(ctx, value); }, child: const Text('Submit'))],
    ));
    if (message == null || !mounted) return;
    try {
      widget.session.checkUser();
      await SupabaseService.client.rpc('report_question_v42', params: {'p_question': q.id, 'p_message': message});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report submitted')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not submit report. Please retry.')));
    }
  }

  void next() => setState(() {
    if (index + 1 < widget.items.length) {
      index++;
    } else {
      finished = true;
    }
  });
  Future<void> jumpToQuestion() async {
    if (submitting || widget.session.busy) return;
    final target = await showPracticeQuestionPicker(
      context,
      current: index,
      statuses: [
        for (final question in widget.items)
          if (widget.session.answers[question.id] case final AnswerResult answer)
            answer.isCorrect ? PracticeQuestionStatus.correct : PracticeQuestionStatus.incorrect
          else if (skipped.contains(question.id))
            PracticeQuestionStatus.skipped
          else
            PracticeQuestionStatus.unattempted,
      ],
    );
    if (mounted && !submitting && !widget.session.busy && target != null) {
      setState(() => index = target);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final theme = Theme.of(context), colors = theme.colorScheme;
      final correctAccent = practiceStatusColor(context, PracticeQuestionStatus.correct);
      if (widget.items.isEmpty) {
        return Scaffold(
          appBar: StudyAppBar(title: const Text('Practice')),
          body: const Center(child: Text('No questions yet')),
        );
      }
      if (finished) {
        final right = completed.values.where((v) => v).length;
        final wrong = completed.length - right;
        final remaining = widget.items.length - completed.length;
        return Scaffold(
          appBar: StudyAppBar(title: const Text('Practice Results')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text('Session complete', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(widget.topicTitle ?? 'Practice',
                  style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                const SizedBox(height: 18),
                PracticeResultSummary(correct: right, incorrect: wrong, remaining: remaining),
                const SizedBox(height: 20),
                if (wrong > 0)
                  FilledButton(
                    onPressed: () => restart(
                      widget.items
                          .where((q) => completed[q.id] == false)
                          .toList(),
                    ),
                    child: const Text('Revise Incorrect Questions'),
                  ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => restart(widget.items),
                  child: const Text('Practice Again'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Back to practice'),
                ),
              ],
            ),
          ),
        );
      }
      final q = widget.items[index], result = widget.session.answers[q.id];
      final choice = picks[q.id],
          locked = result != null,
          busy = submitting || widget.session.busy;
      return Scaffold(
        appBar: StudyAppBar(
          title: Text(widget.topicTitle ?? q.subject),
          homeEnabled: !busy,
          homeConfirmation: 'Leave this practice session? Submitted answers remain saved; unfinished selections will be discarded.',
          actions: [
            IconButton(tooltip: 'Report question', icon: const Icon(Icons.flag_outlined),
              onPressed: busy ? null : () => reportQuestion(q)),
            IconButton(
              tooltip: 'Bookmark',
              onPressed: busy
                  ? null
                  : () => perform(() => widget.session.toggle(q.id)),
              icon: Icon(
                widget.session.bookmarks.contains(q.id)
                    ? Icons.bookmark
                    : Icons.bookmark_border,
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: PinnedStudyList(
            key: ValueKey(index),
            padding: const EdgeInsets.all(16),
            pinThreshold: 460,
            header: [
              PracticeProgressHeader(
                index: index,
                total: widget.items.length,
                difficulty: q.difficulty,
                onJump: busy ? null : jumpToQuestion,
              ),
            ],
            children: [
              if (widget.questionLabels[q.id] case final String label) ...[
                Text(label, style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant, height: 1.4,
                )),
                const SizedBox(height: 8),
              ],
              SelectableText(
                q.prompt.trim(),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600, height: 1.48,
                ),
              ),
              const SizedBox(height: 18),
              for (var i = 0; i < q.options.length; i++)
                PracticeOptionTile(
                  key: ValueKey('practice-option-$i'),
                  index: i,
                  text: q.options[i],
                  chosen: locked ? result.selected == i : choice == i,
                  locked: locked,
                  state: locked
                      ? (result.correct == i ? PracticeOptionState.correct
                        : result.selected == i ? PracticeOptionState.incorrect : PracticeOptionState.idle)
                      : choice == i ? PracticeOptionState.selected : PracticeOptionState.idle,
                  onTap: locked || busy ? null : () {
                    HapticFeedback.selectionClick();
                    setState(() => picks[q.id] = i);
                    if (widget.topicMode) submit(q, i);
                  },
                ),
              if (locked && widget.topicMode)
                OutlinedButton.icon(
                  onPressed: () => toggleExplanation(q.id),
                  icon: Icon(revealed.contains(q.id)
                    ? Icons.expand_less_rounded : Icons.lightbulb_outline_rounded),
                  label: Text(revealed.contains(q.id)
                    ? 'Hide Explanation' : 'View Explanation'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                ),
              if (locked && (!widget.topicMode || revealed.contains(q.id)))
                Container(
                  key: explanationKey,
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border.all(color: colors.primary.withValues(alpha: 0.25)),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.lightbulb_outline_rounded, color: colors.primary, size: 21),
                        const SizedBox(width: 8),
                        Expanded(child: Text('Explanation', style: theme.textTheme.titleMedium)),
                      ]),
                      const SizedBox(height: 12),
                      if (result.correct >= 0 && result.correct < q.options.length)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: correctAccent.withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Correct answer', style: theme.textTheme.labelMedium?.copyWith(
                              color: correctAccent, fontWeight: FontWeight.w700,
                            )),
                            const SizedBox(height: 4),
                            Text(q.options[result.correct], style: theme.textTheme.bodyMedium),
                          ]),
                        ),
                      if (result.explanation.trim().isNotEmpty) ...[
                        const SizedBox(height: 12),
                        SelectableText(result.explanation, style: theme.textTheme.bodyLarge?.copyWith(height: 1.55)),
                      ],
                      ExplanationImages(
                        key: ValueKey(q.id),
                        questionId: q.id,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        bottomNavigationBar: PracticeActionBar(
          primaryLabel: locked
              ? (index + 1 == widget.items.length ? 'View Results' : 'Next Question')
              : 'Submit Answer',
          submitting: submitting,
          onPrimary: busy || (!locked && choice == null)
              ? null
              : locked ? next : () => submit(q, choice!),
          onPrevious: busy || index == 0 ? null : () => setState(() => index--),
          showSkip: !locked,
          onSkip: busy || locked ? null : () {
            skipped.add(q.id);
            next();
          },
        ),
      );
    },
  );
}
