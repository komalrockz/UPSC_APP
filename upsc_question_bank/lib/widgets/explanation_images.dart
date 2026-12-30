import 'package:flutter/material.dart';

import '../services/supabase_service.dart';

class ExplanationImages extends StatefulWidget {
  final String questionId;
  const ExplanationImages({super.key, required this.questionId});
  @override
  State<ExplanationImages> createState() => _ExplanationImagesState();
}

class _ExplanationImagesState extends State<ExplanationImages> {
  late Future<List<String>> images;
  @override
  void initState() {
    super.initState();
    images = load();
  }

  Future<List<String>> load() async {
    final c = SupabaseService.client;
    final paths = await c.rpc(
      'explanation_images',
      params: {'p_question_id': widget.questionId},
    ) as List;
    return Future.wait(
      paths.map(
        (p) => c.storage
            .from('explanation-images')
            .createSignedUrl(p as String, 600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<String>>(
    future: images,
    builder: (context, s) {
      if (s.hasError) {
        return TextButton(
          onPressed: () => setState(() => images = load()),
          child: const Text('Unable to load explanation images. Retry'),
        );
      }
      if (!s.hasData) {
        return const Padding(
          padding: EdgeInsets.all(12),
          child: LinearProgressIndicator(),
        );
      }
      return Column(
        children: [
          for (final url in s.data!)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('Explanation image')),
                      body: Center(
                        child: InteractiveViewer(
                          minScale: 0.5,
                          maxScale: 5,
                          child: Image.network(
                            url,
                            errorBuilder: (_, _, _) =>
                                const Text('Image unavailable'),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    Image.network(
                      url,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) =>
                          const Text('Image unavailable'),
                    ),
                    const Text('Tap to enlarge'),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}
