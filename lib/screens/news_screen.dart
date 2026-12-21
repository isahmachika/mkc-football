import 'package:flutter/material.dart';

import '../api.dart';
import '../helpers.dart';
import '../theme.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  final FootballApi _api = FootballApi();
  late Future<List<Map<String, dynamic>>> _future;

  static const List<String> _leagueWords = [
    'Premier League', 'La Liga', 'Serie A', 'Bundesliga', 'Ligue 1', 'Champions League'
  ];
  static const List<String> _transferWords = [
    'transfer', 'sign', 'deal', 'bid', 'contract', 'loan'
  ];

  @override
  void initState() {
    super.initState();
    _future = _api.news();
  }

  void _reload() => setState(() { _future = _api.news(); });

  List<Map<String, dynamic>> _filter(List<Map<String, dynamic>> items, List<String> words) {
    return items.where((item) {
      final title = asText(item['title']).toLowerCase();
      return words.any((w) => title.contains(w.toLowerCase()));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('News', style: TextStyle(fontWeight: FontWeight.w900)),
          actions: [
            IconButton(icon: const Icon(Icons.refresh), tooltip: 'Refresh', onPressed: _reload),
          ],
          bottom: const TabBar(
            isScrollable: true,
            labelColor: MKCColors.text,
            unselectedLabelColor: MKCColors.muted,
            indicatorColor: MKCColors.text,
            tabs: [
              Tab(text: 'For you'),
              Tab(text: 'Latest'),
              Tab(text: 'Transfers'),
              Tab(text: 'Leagues'),
            ],
          ),
        ),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const LoadingPanel(label: 'Loading news...');
            }
            if (snap.hasError) {
              final err = snap.error;
              return ErrorPanel(
                message: err is ApiException ? err.message : 'News could not be loaded.',
                onRetry: _reload,
              );
            }
            final items = snap.data ?? [];
            if (items.isEmpty) {
              return const InfoPanel(message: 'No news right now.', icon: Icons.newspaper_outlined);
            }
            return TabBarView(
              children: [
                _list(items),
                _list(items),
                _list(_filter(items, _transferWords), empty: 'No transfer news in the latest headlines.'),
                _list(_filter(items, _leagueWords), empty: 'No league news in the latest headlines.'),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _list(List<Map<String, dynamic>> items, {String empty = 'No news here.'}) {
    if (items.isEmpty) {
      return InfoPanel(message: empty, icon: Icons.newspaper_outlined);
    }
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const Divider(height: 24),
        itemBuilder: (context, i) => _newsTile(items[i]),
      ),
    );
  }

  Widget _newsTile(Map<String, dynamic> item) {
    final image = asText(item['image']);
    final published = asText(item['published']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (image.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.network(
                image,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) =>
                    const ColoredBox(color: MKCColors.surface),
              ),
            ),
          ),
        const SizedBox(height: 10),
        Text(asText(item['title'], 'Untitled'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(
          'BBC Sport${published.isEmpty ? '' : ' • ${published.length > 16 ? published.substring(0, 16) : published}'}',
          style: const TextStyle(color: MKCColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}
