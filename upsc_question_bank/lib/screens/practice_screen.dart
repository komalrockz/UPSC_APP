import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/question.dart';
import '../models/session.dart';
import '../widgets/explanation_images.dart';

class PracticeScreen extends StatefulWidget {
  final List<Question> items;
  final PracticeSession session;
  final bool topicMode;
  final String? topicTitle;
  const PracticeScreen({
    super.key,
    required this.items,
    required this.session,
    this.topicMode = false,
    this.topicTitle,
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
    if (revealed.contains(id))
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = explanationKey.currentContext;
        if (mounted && target != null)
          Scrollable.ensureVisible(
            target,
            duration: const Duration(milliseconds: 250),
            alignment: 0.1,
          );
      });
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
        ),
      ),
    );
  }

  Future<void> perform(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request failed. Please retry.')),
        );
    }
  }

  Future<void> submit(Question q, int choice) async {
    if (submitting || widget.session.busy) return;
    setState(() => submitting = true);
    try {
      await widget.session.answer(q, choice);
      final result = widget.session.answers[q.id];
      if (mounted && result != null) {
        setState(() => completed[q.id] = result!.isCorrect);
        HapticFeedback.lightImpact();
      }
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not submit. Please retry.')),
        );
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  void next() => setState(() {
    if (index + 1 < widget.items.length) {
      index++;
    } else {
      finished = true;
    }
  });
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final theme = Theme.of(context), colors = theme.colorScheme;
      final dark = theme.brightness == Brightness.dark;
      final correctAccent = Color(dark ? 0xFF6EE7B7 : 0xFF047857);
      final incorrectAccent = Color(dark ? 0xFFFDA4AF : 0xFFBE123C);
      final correctFill = Color(dark ? 0xFF19332F : 0xFFECFDF5);
      final incorrectFill = Color(dark ? 0xFF30232F : 0xFFFFF1F2);
      final correctBorder = Color(dark ? 0xFF356B58 : 0xFF86BBA5);
      final incorrectBorder = Color(dark ? 0xFF74414E : 0xFFD9A0AD);
      final skippedAccent = Color(dark ? 0xFFFCD34D : 0xFF92600A);
      if (widget.items.isEmpty)
        return Scaffold(
          appBar: AppBar(title: const Text('Practice')),
          body: const Center(child: Text('No questions yet')),
        );
      if (finished) {
        final right = completed.values.where((v) => v).length;
        final wrong = completed.length - right;
        final remaining = widget.items.length - completed.length;
        final accuracy = completed.isEmpty
            ? '—'
            : '${(100 * right / completed.length).round()}%';
        return Scaffold(
          appBar: AppBar(title: const Text('Practice Results')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Icon(
                  Icons.emoji_events_outlined,
                  size: 64,
                  color: colors.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Session complete',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                Text(
                  widget.topicTitle ?? 'Practice',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text('Accuracy', style: theme.textTheme.labelLarge),
                        Text(accuracy, style: theme.textTheme.headlineMedium),
                        Text(
                          '${widget.items.length} total questions · ${completed.length} submitted',
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            if (right > 0)
                              Expanded(
                                flex: right,
                                child: Container(
                                  height: 8,
                                  color: correctAccent,
                                ),
                              ),
                            if (wrong > 0)
                              Expanded(
                                flex: wrong,
                                child: Container(
                                  height: 8,
                                  color: incorrectAccent,
                                ),
                              ),
                            if (remaining > 0)
                              Expanded(
                                flex: remaining,
                                child: Container(
                                  height: 8,
                                  color: colors.outline,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '$right correct · $wrong incorrect · $remaining not submitted',
                        ),
                      ],
                    ),
                  ),
                ),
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
        appBar: AppBar(
          title: Text(widget.topicTitle ?? q.subject),
          actions: [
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
          child: ListView(
            key: ValueKey(index),
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Text(
                    'QUESTION ${index + 1} / ${widget.items.length}',
                    style: theme.textTheme.labelLarge,
                  ),
                  const Spacer(),
                  Text(q.difficulty.toUpperCase()),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: (index + 1) / widget.items.length,
                borderRadius: BorderRadius.circular(10),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 52,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.items.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    final id = widget.items[i].id;
                    final answer = widget.session.answers[id];
                    final status = answer != null
                        ? (answer.isCorrect ? 'Correct' : 'Incorrect')
                        : skipped.contains(id)
                        ? 'Skipped'
                        : 'Unattempted';
                    final accent = answer != null
                        ? (answer.isCorrect ? correctAccent : incorrectAccent)
                        : skipped.contains(id)
                        ? skippedAccent
                        : colors.outline;
                    return Tooltip(
                      message: status,
                      child: ChoiceChip(
                        label: Text('${i + 1}'),
                        selected: i == index,
                        showCheckmark: false,
                        backgroundColor: Color.alphaBlend(
                          accent.withAlpha(35),
                          colors.surface,
                        ),
                        selectedColor: Color.alphaBlend(
                          accent.withAlpha(55),
                          colors.surface,
                        ),
                        side: BorderSide(
                          color: i == index ? colors.primary : accent,
                          width: i == index ? 2 : 1,
                        ),
                        onSelected: busy
                            ? null
                            : (_) => setState(() => index = i),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text('● Correct', style: TextStyle(color: correctAccent)),
                  Text('● Incorrect', style: TextStyle(color: incorrectAccent)),
                  Text('● Skipped', style: TextStyle(color: skippedAccent)),
                  const Text('○ Unattempted'),
                ],
              ),
              const SizedBox(height: 20),
              Text(q.prompt, style: theme.textTheme.titleLarge),
              const SizedBox(height: 20),
              for (var i = 0; i < q.options.length; i++)
                Builder(
                  builder: (context) {
                    final selected = locked
                        ? result!.selected == i
                        : choice == i;
                    final right = locked && result!.correct == i;
                    final wrong = locked && selected && !right;
                    final accent = right
                        ? correctAccent
                        : wrong
                        ? incorrectAccent
                        : colors.primary;
                    final highlighted = selected || right;
                    final fill = right
                        ? correctFill
                        : wrong
                        ? incorrectFill
                        : highlighted
                        ? Color.alphaBlend(accent.withAlpha(30), colors.surface)
                        : colors.surface;
                    final border = right
                        ? correctBorder
                        : wrong
                        ? incorrectBorder
                        : highlighted
                        ? accent
                        : colors.outlineVariant;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Semantics(
                        selected: selected,
                        button: true,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          decoration: BoxDecoration(
                            color: fill,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: border, width: 1),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: locked || busy
                                  ? null
                                  : () {
                                      HapticFeedback.selectionClick();
                                      setState(() => picks[q.id] = i);
                                      if (widget.topicMode) submit(q, i);
                                    },
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: highlighted
                                          ? Color.alphaBlend(
                                              accent.withAlpha(40),
                                              colors.surface,
                                            )
                                          : colors.surfaceContainerHighest,
                                      foregroundColor: highlighted
                                          ? accent
                                          : colors.onSurface,
                                      child: Text(String.fromCharCode(65 + i)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(child: Text(q.options[i])),
                                    Icon(
                                      right
                                          ? Icons.check_circle
                                          : wrong
                                          ? Icons.cancel
                                          : selected
                                          ? Icons.radio_button_checked
                                          : Icons.radio_button_unchecked,
                                      color: selected || right
                                          ? accent
                                          : colors.outline,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              if (locked && widget.topicMode)
                OutlinedButton(
                  onPressed: () => toggleExplanation(q.id),
                  child: Text(
                    revealed.contains(q.id)
                        ? 'Hide Explanation'
                        : 'View Explanation',
                  ),
                ),
              if (locked && (!widget.topicMode || revealed.contains(q.id)))
                Card(
                  key: explanationKey,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result!.isCorrect
                              ? 'Correct answer!'
                              : 'Not quite — keep learning',
                          style: theme.textTheme.titleLarge,
                        ),
                        const Divider(),
                        if (result!.correct >= 0 &&
                            result!.correct < q.options.length)
                          Text('Answer: ${q.options[result!.correct]}'),
                        const SizedBox(height: 8),
                        if (result!.explanation.trim().isNotEmpty)
                          Text(result!.explanation),
                        ExplanationImages(
                          key: ValueKey(q.id),
                          questionId: q.id,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: busy || (!locked && choice == null)
                        ? null
                        : locked
                        ? next
                        : () => submit(q, choice!),
                    child: submitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            locked
                                ? (index + 1 == widget.items.length
                                      ? 'View Results'
                                      : 'Next Question')
                                : 'Submit Answer',
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: busy || index == 0
                          ? null
                          : () => setState(() => index--),
                      child: const Text('Previous'),
                    ),
                    if (!locked)
                      TextButton(
                        onPressed: busy
                            ? null
                            : () {
                                skipped.add(q.id);
                                next();
                              },
                        child: const Text('Skip'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
