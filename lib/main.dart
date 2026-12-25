import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  runApp(const BhaktiWorldApp());
}

class BhaktiWorldApp extends StatelessWidget {
  const BhaktiWorldApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bhakti World',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF6F00),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    GeneratorTab(),
    WebStudioTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Bhakti World',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: _pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_awesome),
            label: 'Generate',
          ),
          NavigationDestination(
            icon: Icon(Icons.public),
            label: 'Web Studio',
          ),
        ],
      ),
    );
  }
}

class GeneratorTab extends StatefulWidget {
  const GeneratorTab({super.key});

  @override
  State<GeneratorTab> createState() => _GeneratorTabState();
}

class _GeneratorTabState extends State<GeneratorTab> {
  final TextEditingController _promptController = TextEditingController();
  final TextEditingController _apiUrlController = TextEditingController(
    text: 'https://YOUR-BACKEND-URL.com/generate',
  );

  String _aspectRatio = '9:16';
  bool _isLoading = false;
  String _statusMessage = 'प्रॉम्प्ट लिखें और वीडियो जनरेट करें।';
  String? _videoUrl;

  Future<void> _generateVideo() async {
    final prompt = _promptController.text.trim();
    final apiUrl = _apiUrlController.text.trim();

    if (prompt.isEmpty) {
      setState(() => _statusMessage = 'कृपया पहले प्रॉम्प्ट लिखें।');
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = 'वीडियो जनरेशन रिक्वेस्ट भेजी जा रही है...';
      _videoUrl = null;
    });

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'prompt': prompt,
          'aspect_ratio': _aspectRatio,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _videoUrl = data['video_url']?.toString();
          _statusMessage = _videoUrl != null
              ? 'वीडियो तैयार है!'
              : 'रिस्पॉन्स मिला, लेकिन video_url खाली है।';
        });
      } else {
        setState(() {
          _statusMessage = 'सर्वर एरर: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage =
            'API कनेक्ट नहीं हो पाई। अपना Backend URL सेट करें या Web Studio टैब का उपयोग करें।';
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _promptController.dispose();
    _apiUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _apiUrlController,
            decoration: const InputDecoration(
              labelText: 'Backend API Endpoint',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.link),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _promptController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Video Prompt',
              hintText:
                  'उदाहरण: Glowing temple at sunrise with floating diyas, cinematic 4K...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text('Aspect Ratio: '),
              const SizedBox(width: 12),
              ChoiceChip(
                label: const Text('9:16 (Reels/Shorts)'),
                selected: _aspectRatio == '9:16',
                onSelected: (_) => setState(() => _aspectRatio = '9:16'),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('16:9 (YouTube)'),
                selected: _aspectRatio == '16:9',
                onSelected: (_) => setState(() => _aspectRatio = '16:9'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : _generateVideo,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.movie_creation),
            label: Text(_isLoading ? 'Generating...' : 'Generate Video'),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _statusMessage,
                    style: const TextStyle(fontSize: 15),
                  ),
                  if (_videoUrl != null) ...[
                    const SizedBox(height: 8),
                    SelectableText(
                      'Video URL: $_videoUrl',
                      style: const TextStyle(color: Colors.orangeAccent),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WebStudioTab extends StatefulWidget {
  const WebStudioTab({super.key});

  @override
  State<WebStudioTab> createState() => _WebStudioTabState();
}

class _WebStudioTabState extends State<WebStudioTab> {
  late final WebViewController _controller;

  final String _studioUrl = 'https://huggingface.co/spaces';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(_studioUrl));
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: _controller);
  }
}
