import '../core/utils/natural_sort.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../services/supabase_service.dart';

class PdfLibraryScreen extends StatefulWidget {
  final String userId;
  final bool embedded;
  const PdfLibraryScreen({
    super.key,
    required this.userId,
    this.embedded = false,
  });
  @override
  State<PdfLibraryScreen> createState() => _PdfLibraryScreenState();
}

class _PdfLibraryScreenState extends State<PdfLibraryScreen> {
  final db = SupabaseService.client;
  List<Map<String, dynamic>> docs = [];
  Set<String> saved = {};
  Map<String, int> progress = {};
  String query = '', subject = '', topic = '';
  bool loading = true, premium = false, onlySaved = false, busy = false;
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
    if (!valid) return;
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
        if (!docs.any((d) => category(d, 'topics') == topic)) topic = '';
      });
    } catch (_) {
      if (valid)
        setState(() => error = 'Unable to load study PDFs. Please retry.');
    } finally {
      if (valid) setState(() => loading = false);
    }
  }

  String name(Map<String, dynamic> d, String key) => d[key]?.toString() ?? '';
  String category(Map<String, dynamic> d, String key) =>
      (d[key] as Map?)?['name']?.toString() ?? '';
  void message(String text) {
    if (valid)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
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
      message('An active premium subscription is required.');
      return;
    }
    setState(() => busy = true);
    try {
      final url = await db.storage
          .from('study-pdfs')
          .createSignedUrl(d['storage_path'] as String, 300);
      if (!valid) return;
      final id = d['id'] as String;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => _PdfReader(
            userId: widget.userId,
            id: id,
            title: name(d, 'title'),
            url: url,
            initialPage: progress[id] ?? 1,
          ),
        ),
      );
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
  ) => DropdownButton<String>(
    value: values.contains(value) ? value : '',
    isExpanded: true,
    items: [
      DropdownMenuItem(value: '', child: Text(label)),
      ...values
          .where((v) => v.isNotEmpty)
          .map(
            (v) => DropdownMenuItem(
              value: v,
              child: Text(v, overflow: TextOverflow.ellipsis),
            ),
          ),
    ],
    onChanged: (v) => change(v ?? ''),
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
              (!onlySaved || saved.contains(d['id'])) &&
              (subject.isEmpty || category(d, 'subjects') == subject) &&
              (topic.isEmpty || category(d, 'topics') == topic) &&
              ('${name(d, 'title')} ${name(d, 'description')} ${category(d, 'subjects')} ${category(d, 'topics')}')
                  .toLowerCase()
                  .contains(query.toLowerCase()),
        )
        .toList();
    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                onChanged: (v) => setState(() => query = v.trim()),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search study material',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: filter(
                      subject,
                      subjects,
                      'All subjects',
                      (v) => setState(() {
                        subject = v;
                        topic = '';
                      }),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: filter(
                      topic,
                      topics,
                      'All topics',
                      (v) => setState(() => topic = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilterChip(
                label: const Text('Bookmarks only'),
                selected: onlySaved,
                onSelected: (v) => setState(() => onlySaved = v),
              ),
            ],
          ),
        ),
        if (loading) const LinearProgressIndicator(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                if (error != null)
                  ListTile(
                    title: Text(error!),
                    trailing: TextButton(
                      onPressed: load,
                      child: const Text('Retry'),
                    ),
                  ),
                if (!loading && error == null && visible.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Icon(Icons.menu_book_outlined, size: 48),
                        SizedBox(height: 16),
                        Text(
                          'No study PDFs found',
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Try changing your filters or pull down to refresh.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                for (final d in visible)
                  Card(
                    child: ListTile(
                      leading: Icon(
                        d['is_premium'] == true && !premium
                            ? Icons.lock_outline
                            : Icons.picture_as_pdf,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(name(d, 'title')),
                      subtitle: Text(
                        [
                          category(d, 'subjects'),
                          category(d, 'topics'),
                          if (d['page_count'] != null)
                            '${d['page_count']} pages',
                          d['is_premium'] == true ? 'Premium' : 'Free',
                          if (progress.containsKey(d['id']))
                            'Resume page ${progress[d['id']]}',
                        ].where((s) => s.isNotEmpty).join(' • '),
                      ),
                      onTap: busy ? null : () => open(d),
                      trailing: IconButton(
                        onPressed: busy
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
            ),
          ),
        ),
      ],
    );
    return widget.embedded
        ? content
        : Scaffold(
            appBar: AppBar(title: const Text('PDF Library')),
            body: SafeArea(child: content),
          );
  }
}

class _PdfReader extends StatefulWidget {
  final String userId, id, title, url;
  final int initialPage;
  const _PdfReader({
    required this.userId,
    required this.id,
    required this.title,
    required this.url,
    required this.initialPage,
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
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.title),
      actions: [if (page != null) Center(child: Text('Page $page  '))],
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
