import '../widgets/practice_design.dart';
import '../widgets/study_score_panel.dart';
import '../widgets/study_app_bar.dart';
import '../widgets/pinned_study_list.dart';
import 'dart:async';
import 'package:flutter/material.dart';

import '../models/question.dart';
import '../models/question_paper.dart';
import '../models/session.dart';
import 'paper_answer_sheet.dart';
export 'paper_answer_sheet.dart' show PaperAnswerSheet;

class PaperTestScreen extends StatefulWidget {
  final PracticeSession session;
  final QuestionPaper paper;
  final Duration duration;
  final String? titleOverride;
  final Future<void> Function(PaperRun)? onCompleted;
  final Widget Function(BuildContext, PaperRun)? resultActionBuilder;
  const PaperTestScreen({super.key, required this.session, required this.paper,
    this.duration = paperDuration, this.titleOverride, this.resultActionBuilder, this.onCompleted});

  @override
  State<PaperTestScreen> createState() => _PaperTestScreenState();
}

class _PaperTestScreenState extends State<PaperTestScreen> with WidgetsBindingObserver {
  late PaperRun run;
  String get paperTitle => widget.titleOverride ?? widget.paper.title;
  Timer? timer;
  int index = 0;
  bool saving = false, failed = false, confirming = false;
  BuildContext? dialogContext, paletteContext;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reset();
  }

  void _reset() {
    timer?.cancel();
    run = PaperRun(widget.paper, startedAt: DateTime.now(), duration: widget.duration);
    index = 0;
    saving = false;
    failed = false;
    timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted || run.frozen) return;
    if (run.expired(DateTime.now())) {
      final dialog = dialogContext;
      if (dialog != null && dialog.mounted && ModalRoute.of(dialog)?.isCurrent == true) {
        Navigator.of(dialog).pop(false);
      }
      final palette = paletteContext;
      if (palette != null && palette.mounted && ModalRoute.of(palette)?.isCurrent == true) {
        Navigator.of(palette).pop();
      }
      unawaited(_submit());
    } else {
      setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tick();
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<bool> _confirm(String title, String detail, String action) async {
    if (confirming) return false;
    confirming = true;
    try {
      return await showDialog<bool>(
        context: context,
        builder: (dialog) {
          dialogContext = dialog;
          return AlertDialog(
            title: Text(title),
            content: Text(detail),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(action)),
            ],
          );
        },
      ) ?? false;
    } finally {
      confirming = false;
      dialogContext = null;
    }
  }

  Future<void> _confirmSubmit() async {
    if (run.frozen || saving) return;
    final approved = await _confirm('Submit test?',
      'Total: ${run.paper.questions.length}\nAnswered: ${run.answered}\nNot answered: ${run.unattempted}\nTime left: ${paperClock(run.secondsLeft(DateTime.now()))}\n\nYou cannot change answers after submission.',
      'Submit Test');
    if (mounted && approved && !run.frozen) await _submit();
  }

  Future<void> _submit() async {
    if (!mounted || saving || (run.complete && !failed)) return;
    timer?.cancel();
    setState(() {
      run.freeze(DateTime.now());
      saving = true;
      failed = false;
    });
    try {
      final session = widget.session;
      if (run.pending.isNotEmpty) session.checkUser();
      for (final q in run.pending.toList()) {
        if (!mounted) return;
        if (session.busy) throw StateError('Another request is in progress');
        session.answers.remove(q.id);
        await session.answer(q, run.selection(q)!);
        final result = session.answers[q.id];
        if (result == null) throw StateError('No grading response');
        if (!mounted) return;
        run.record(q, result);
        setState(() {});
      }
      if (widget.onCompleted != null) await widget.onCompleted!(run);
    } catch (error, stack) {
      debugPrint('PAPER SUBMISSION ERROR: $error');
      debugPrintStack(stackTrace: stack);
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _leave() async {
    if (saving || confirming) return;
    if (run.complete && !failed) {
      Navigator.pop(context);
      return;
    }
    final approved = await _confirm('Leave test?',
      run.frozen
        ? 'Any answers already saved remain in your practice history. Unsaved answers and this result will be lost.'
        : 'This unfinished test will be discarded. No answers have been submitted.',
      'Leave Test');
    if (mounted && approved && !saving) Navigator.pop(context);
  }

  void _choose(Question q, int? value) {
    if (run.choose(q, value, DateTime.now())) {
      setState(() {});
    } else {
      _tick();
    }
  }

  void _mark(Question q) {
    if (run.toggleMark(q, DateTime.now())) {
      setState(() {});
    } else {
      _tick();
    }
  }

  void _jump(int target) {
    if (!run.frozen && !run.expired(DateTime.now())) {
      setState(() => index = target);
    } else {
      _tick();
    }
  }

  Color _paletteColor(Question q, ColorScheme colors) {
    if (run.marked(q)) return colors.tertiary;
    if (run.selection(q) != null) return colors.primary;
    return colors.outline;
  }

  Future<void> _palette() async {
    if (run.frozen) return;
    final choice = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) {
        paletteContext = sheet;
        return SafeArea(child: Padding(
        padding: const EdgeInsets.all(20),
        child: SizedBox(height: MediaQuery.sizeOf(sheet).height * .55,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Question palette', style: Theme.of(sheet).textTheme.titleLarge),
            const Text('Outlined: not answered · Primary: answered · Flag: marked'),
            const SizedBox(height: 12),
            Expanded(child: GridView.builder(
              itemCount: run.paper.questions.length,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 64, mainAxisExtent: 48, crossAxisSpacing: 6, mainAxisSpacing: 6),
              itemBuilder: (context, i) {
                final q = run.paper.questions[i];
                final color = _paletteColor(q, Theme.of(context).colorScheme);
                return OutlinedButton(
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: color,
                    side: BorderSide(color: color, width: index == i ? 2 : 1)),
                  onPressed: () => Navigator.pop(sheet, i),
                  child: Text('${i+1}${run.marked(q) ? ' ⚑' : ''}'),
                );
              },
            )),
          ]),
        ),
      ));
      },
    );
    paletteContext = null;
    if (mounted && choice != null) _jump(choice);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.paper.questions.isEmpty) {
      return Scaffold(appBar: StudyAppBar(title: const Text('Test')),
        body: const Center(child: Text('No available questions.')));
    }
    final done = run.complete && !saving && !failed;
    return PopScope(
      canPop: done,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Scaffold(
        appBar: StudyAppBar(
          showHome: done,
          leading: IconButton(icon: const Icon(Icons.arrow_back), tooltip: 'Back', onPressed: saving ? null : _leave),
          title: Text(done ? 'Test Result' : paperTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            if (!run.frozen)
              Padding(padding: const EdgeInsets.only(right: 12), child: Chip(
                avatar: const Icon(Icons.timer_outlined, size: 18),
                label: Text(paperClock(run.secondsLeft(DateTime.now()))),
              )),
          ],
        ),
        body: SafeArea(child: run.frozen
          ? (done ? _result(context) : _submission(context))
          : _questions(context)),
      ),
    );
  }

  Widget _questions(BuildContext context) {
    final q = run.paper.questions[index];
    final colors = Theme.of(context).colorScheme;
    return PinnedStudyList(
      pinThreshold: 510,
      contentKey: ValueKey(index),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      header: [
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8, runSpacing: 4, children: [
          Text('${run.answered} / ${run.paper.questions.length} answered',
            style: Theme.of(context).textTheme.labelLarge),
          TextButton.icon(onPressed: _palette, icon: const Icon(Icons.grid_view_rounded, size: 18),
            label: const Text('Questions')),
        ]),
        LinearProgressIndicator(
          value: run.answered / run.paper.questions.length, minHeight: 4,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
      footer: [
        Column(children: [
        Row(children: [
          Expanded(child: OutlinedButton(
            onPressed: index == 0 ? null : () => _jump(index-1), child: const Text('Previous'))),
          const SizedBox(width: 6),
          IconButton(
            tooltip: run.marked(q) ? 'Remove review mark' : 'Mark for review',
            onPressed: () => _mark(q),
            icon: Icon(run.marked(q) ? Icons.flag : Icons.outlined_flag), color: colors.tertiary),
          const SizedBox(width: 6),
          Expanded(child: OutlinedButton(
            onPressed: index+1 >= run.paper.questions.length ? null : () => _jump(index+1),
            child: const Text('Next'))),
        ]),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: FilledButton(
          onPressed: _confirmSubmit, child: const Text('Submit Test'))),
      ]),
    ],
      children: [
          Text('Question ${index+1} of ${run.paper.questions.length}',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: colors.primary)),
          const SizedBox(height: 8),
          SelectableText(q.prompt.trim(), style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600, height: 1.48)),
          const SizedBox(height: 16),
          for (var i = 0; i < q.options.length; i++)
            PracticeOptionTile(
              key: ValueKey('paper-option-$i'),
              index: i, text: q.options[i],
              chosen: run.selection(q) == i, locked: false,
              state: run.selection(q) == i ? PracticeOptionState.selected : PracticeOptionState.idle,
              onTap: () => _choose(q, i),
            ),
          if (run.selection(q) != null)
            TextButton(onPressed: () => _choose(q, null), child: const Text('Clear answer')),
      ]);
  }

  Widget _submission(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(24),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      if (saving) const CircularProgressIndicator(),
      if (failed) const Icon(Icons.cloud_off_outlined, size: 48),
      const SizedBox(height: 16),
      Text(saving ? 'Submitting your test…' : 'Submission incomplete',
        style: Theme.of(context).textTheme.titleLarge),
      Text('${run.saved} of ${run.answered} answers saved'),
      const SizedBox(height: 12),
      if (failed) ...[
        Text(run.complete && widget.onCompleted != null
          ? 'Answers graded, but test history could not be saved. Retry to save your result.'
          : 'Check your connection. Confirmed answers are kept. Retry the remaining answers; your selections are locked.'),
        const SizedBox(height: 16),
        FilledButton(onPressed: saving ? null : _submit, child: const Text('Retry submission')),
      ],
    ]),
  ));

  Widget _result(BuildContext context) {
    final total = run.paper.questions.length;
    final ratio = total == 0 ? 0.0 : run.correct / total;
    final groups = <String, List<Question>>{};
    for (final q in run.paper.questions) {
      (groups[q.subject] ??= []).add(q);
    }
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(paperTitle, style: Theme.of(context).textTheme.titleLarge),
      if (run.paper.exam.demo) const Text('Demo practice (not PYQ)'),
      const SizedBox(height: 16),
      StudyScorePanel(
        label: 'Practice score',
        value: '${run.correct} / $total',
        detail: '${(ratio * 100).round()}% · No negative marking',
        fraction: ratio,
        metrics: [
          (label: 'Correct', value: '${run.correct}', color: practiceStatusColor(context, PracticeQuestionStatus.correct)),
          (label: 'Incorrect', value: '${run.incorrect}', color: practiceStatusColor(context, PracticeQuestionStatus.incorrect)),
          (label: 'Unanswered', value: '${run.unattempted}', color: null),
          (label: 'Time taken', value: paperClock(run.elapsedSeconds), color: null),
        ],
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => PaperAnswerSheet(run: run))),
        icon: const Icon(Icons.fact_check_outlined), label: const Text('Answer Sheet & Explanations')),
      if (widget.resultActionBuilder != null) ...[
        const SizedBox(height: 12),
        widget.resultActionBuilder!(context, run),
      ],
      const SizedBox(height: 12),
      Text('Subject-wise analysis', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      for (final entry in groups.entries)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(entry.key),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${entry.value.where((q) => run.grade(q) != null).length} answered'),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: entry.value.isEmpty ? 0.0 : entry.value.where((q) => run.grade(q)?.isCorrect == true).length / entry.value.length),
            ],
          ),
          trailing: Text('${entry.value.where((q) => run.grade(q)?.isCorrect == true).length} / ${entry.value.length}'),
        ),
      const SizedBox(height: 16),
      OutlinedButton.icon(onPressed: () => setState(_reset), icon: const Icon(Icons.replay),
        label: const Text('Re-attempt Test')),
      TextButton(onPressed: () => Navigator.pop(context), child: Text(widget.titleOverride == null ? 'Back to question papers' : 'Back to daily tests')),
    ]);
  }


}
