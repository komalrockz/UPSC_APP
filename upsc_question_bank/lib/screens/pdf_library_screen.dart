import '../widgets/study_app_bar.dart';
import '../widgets/study_dropdown.dart';
import '../widgets/pinned_study_list.dart';
import '../core/utils/natural_sort.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'subscription_screen.dart';
import 'package:pdfrx/pdfrx.dart';

import '../services/supabase_service.dart';

class PdfLibraryScreen extends StatefulWidget {
  final String userId;
  final bool embedded;
  final String screenTitle;
  const PdfLibraryScreen({
    super.key,
    required this.userId,
    this.embedded = false,
    this.screenTitle = 'PDF Library',
  });
  @override
  State<PdfLibraryScreen> createState() => _PdfLibraryScreenState();
}

class _PdfLibraryScreenState extends State<PdfLibraryScreen> {
  final db = SupabaseService.client;
  List<Map<String, dynamic>> docs = [];
  Set<String> saved = {};
  Map<String, int> progress = {};
  String subject = '', topic = '';
  bool loading = true, premium = false, busy = false, fetching = false;
  String shelf = 'all';
  String? error;
  bool get valid => mounted && db.auth.currentUser?.id == widget.userId;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<List<Map<String, dynamic>>> pages(
    Future<List<Map<String, dynamic>>> Function(int, int) fetch,
  ) async {
    final result = <Map<String, dynamic>>[];
    for (int i = 0; ; i += 100) {
      if (!valid) throw StateError('Session changed');
      final rows = await fetch(i, i + 99);
      result.addAll(rows);
      if (rows.length < 100) return result;
    }
  }

  Future<void> load() async {
    if (!valid || fetching) return;
    fetching = true;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final rows = await pages(
        (a, b) async => await db
            .from('pdf_documents')
            .select(
              'id,title,description,storage_path,is_premium,page_count,subjects!inner(name),topics!pdf_topic_subject_fk(name)',
            )
            .eq('status', 'published')
            .order('id')
            .range(a, b),
      );
      final marks = await pages(
        (a, b) async => await db
            .from('pdf_bookmarks')
            .select('document_id')
            .eq('user_id', widget.userId)
            .order('document_id')
            .range(a, b),
      );
      final positions = await pages(
        (a, b) async => await db
            .from('pdf_reading_progress')
            .select('document_id,last_page')
            .eq('user_id', widget.userId)
            .order('document_id')
            .range(a, b),
      );
      final now = DateTime.now().toUtc().toIso8601String();
      final subs = await db
          .from('subscriptions')
          .select('id')
          .eq('user_id', widget.userId)
          .eq('status', 'active')
          .lte('starts_at', now)
          .gt('expires_at', now)
          .limit(1);
      if (!valid) return;
      setState(() {
        docs = rows
          ..sort((a, b) => naturalCompare(name(a, 'title'), name(b, 'title')));
        saved = marks.map((r) => r['document_id'] as String).toSet();
        progress = {
          for (final r in positions)
            r['document_id'] as String: r['last_page'] as int,
        };
        premium = subs.isNotEmpty;
        if (!docs.any((d) => category(d, 'subjects') == subject)) subject = '';
        if (!docs.any((d) => category(d, 'topics') == topic &&
            (subject.isEmpty || category(d, 'subjects') == subject))) {
          topic = '';
        }
      });
    } catch (e) {
      debugPrint('Study material load error: $e');
      if (valid) {
        setState(() => error = 'Unable to load study PDFs. Please retry.');
      }
    } finally {
      fetching = false;
      if (valid) setState(() => loading = false);
    }
  }

  String name(Map<String, dynamic> d, String key) => d[key]?.toString() ?? '';
  String category(Map<String, dynamic> d, String key) =>
      (d[key] as Map?)?['name']?.toString() ?? '';
  void message(String text) {
    if (valid) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> toggle(String id) async {
    if (busy || !valid) return;
    setState(() => busy = true);
    try {
      if (saved.contains(id)) {
        await db
            .from('pdf_bookmarks')
            .delete()
            .eq('user_id', widget.userId)
            .eq('document_id', id);
        if (valid) setState(() => saved.remove(id));
      } else {
        await db.from('pdf_bookmarks').insert({
          'user_id': widget.userId,
          'document_id': id,
        });
        if (valid) setState(() => saved.add(id));
      }
    } catch (_) {
      message('Unable to update bookmark.');
    } finally {
      if (valid) setState(() => busy = false);
    }
  }

  Future<void> open(Map<String, dynamic> d) async {
    if (busy || !valid) return;
    if (d['is_premium'] == true && !premium) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) =>
          SubscriptionScreen(userId: widget.userId, refreshContent: load)));
      if (valid) await load();
      return;
    }
    setState(() => busy = true);
    try {
      final url = await db.storage
          .from('study-pdfs')
          .createSignedUrl(d['storage_path'] as String, 300);
      if (!valid) return;
      final id = d['id'] as String;
      Future<void> pendingProgress = Future.value();
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => _PdfReader(
            userId: widget.userId,
            id: id,
            title: name(d, 'title'),
            url: url,
            initialPage: progress[id] ?? 1,
            onPendingWrite: (pending) => pendingProgress = pending,
          ),
        ),
      );
      await pendingProgress;
      if (valid) await load();
    } catch (_) {
      message('Unable to open PDF. Refresh and try again.');
    } finally {
      if (valid) setState(() => busy = false);
    }
  }

  Widget filter(
    String value,
    Set<String> values,
    String label,
    ValueChanged<String> change,
  ) => StudyDropdown(
    label: label == 'All subjects' ? 'Subject' : 'Topic',
    allLabel: label, value: value, values: values, onChanged: change,
  );
  @override
  Widget build(BuildContext context) {
    final subjects = docs.map((d) => category(d, 'subjects')).toSet();
    final topics = docs
        .where((d) => subject.isEmpty || category(d, 'subjects') == subject)
        .map((d) => category(d, 'topics'))
        .toSet();
    final visible = docs
        .where(
          (d) =>
              (shelf != 'saved' || saved.contains(d['id'])) &&
              (subject.isEmpty || category(d, 'subjects') == subject) &&
              (topic.isEmpty || category(d, 'topics') == topic),
        )
        .toList();
    final content = PinnedStudyList(
      pinThreshold: 460,
      onRefresh: load,
      header: [

              LayoutBuilder(builder: (context, constraints) {
                final first = filter(subject, subjects, 'All subjects', (v) =>
                  setState(() { subject = v; topic = ''; }));
                final second = filter(topic, topics, 'All topics', (v) =>
                  setState(() => topic = v));
                final minimum = 145 * MediaQuery.textScalerOf(context).scale(1);
                return constraints.maxWidth >= 2 * minimum + 12
                    ? Row(children: [
                        Expanded(child: first), const SizedBox(width: 12), Expanded(child: second),
                      ])
                    : Column(children: [first, const SizedBox(height: 8), second]);
              }),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'all', label: Text('All Notes')),
                    ButtonSegment(value: 'saved', label: Text('Bookmarks')),
                  ],
                  selected: {shelf},
                  onSelectionChanged: (selection) =>
                      setState(() => shelf = selection.first),
                ),
              ),
      ],
      children: [
        if (loading) const LinearProgressIndicator(),
                if (error != null)
                  ListTile(
                    title: Text(error!),
                    trailing: TextButton(
                      onPressed: load,
                      child: const Text('Retry'),
                    ),
                  ),
                if (!loading && error == null && visible.isEmpty)
                  Padding(
                    padding: EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Icon(Icons.menu_book_outlined, size: 48),
                        SizedBox(height: 16),
                        Text(
                          shelf == 'saved' && saved.isEmpty
                              ? 'No bookmarked notes yet'
                              : docs.isEmpty ? 'No study PDFs published yet' : 'No matching study PDFs',
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 8),
                        Text(
                          shelf == 'saved' && saved.isEmpty
                              ? 'Tap the bookmark icon beside a PDF in All Notes.'
                              : docs.isEmpty ? 'Published PDF notes will appear here.' : 'Try changing your filters or pull down to refresh.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                for (final d in visible)
                  Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      leading: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          d['is_premium'] == true && !premium ? Icons.lock_outline : Icons.picture_as_pdf_outlined,
                          color: Theme.of(context).colorScheme.primary, size: 22,
                        ),
                      ),
                      title: Text(name(d, 'title'), style: Theme.of(context).textTheme.titleMedium),
                      subtitle: Text(
                        [
                          category(d, 'subjects'),
                          category(d, 'topics'),
                          if (name(d, 'description').isNotEmpty) name(d, 'description'),
                          if (d['page_count'] != null)
                            '${d['page_count']} pages',
                          d['is_premium'] == true ? 'Premium' : 'Free',
                        ].where((s) => s.isNotEmpty).join(' • '),
                      ),
                      onTap: busy || loading ? null : () => open(d),
                      trailing: IconButton(
                        tooltip: saved.contains(d['id'])
                            ? 'Remove bookmark' : 'Bookmark PDF',
                        onPressed: busy || loading
                            ? null
                            : () => toggle(d['id'] as String),
                        icon: Icon(
                          saved.contains(d['id'])
                              ? Icons.bookmark
                              : Icons.bookmark_border,
                        ),
                      ),
                    ),
                  ),
      ],
    );
    return widget.embedded
        ? content
        : Scaffold(
            appBar: StudyAppBar(title: Text(widget.screenTitle)),
            body: SafeArea(child: content),
          );
  }
}

class _PdfReader extends StatefulWidget {
  final String userId, id, title, url;
  final int initialPage;
  final ValueChanged<Future<void>> onPendingWrite;
  const _PdfReader({
    required this.userId,
    required this.id,
    required this.title,
    required this.url,
    required this.initialPage,
    required this.onPendingWrite,
  });
  @override
  State<_PdfReader> createState() => _PdfReaderState();
}

class _PdfReaderState extends State<_PdfReader> {
  final controller = PdfViewerController();
  int? page;
  Future<void> writes = Future.value();
  bool failed = false;
  void save(int? value) {
    if (value == null || value < 1 || value == page) return;
    if (mounted) setState(() => page = value);
    writes = writes.then((_) async {
      final db = SupabaseService.client;
      if (db.auth.currentUser?.id != widget.userId) return;
      try {
        await db.from('pdf_reading_progress').upsert({
          'user_id': widget.userId,
          'document_id': widget.id,
          'last_page': value,
        }, onConflict: 'user_id,document_id');
      } catch (_) {
        if (mounted) setState(() => failed = true);
      }
    });
    widget.onPendingWrite(writes);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: StudyAppBar(
      title: Text(widget.title),
      actions: [if (page != null) Center(child: Text(' $page '))],
    ),
    body: Column(
      children: [
        if (failed) const Text('Reading progress could not be saved.'),
        Expanded(
          child: PdfViewer.uri(
            Uri.parse(widget.url),
            controller: controller,
            initialPageNumber: widget.initialPage,
            params: PdfViewerParams(onPageChanged: save),
          ),
        ),
      ],
    ),
  );
}
