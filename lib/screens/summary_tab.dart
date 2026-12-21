import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../helpers.dart';
import '../theme.dart';

/// Summary tab: official highlights, match events and statistics.
/// Each part loads on its own, so one slow or failing source does not hide the others.
class SummaryTab extends StatelessWidget {
  final Fx fx;
  const SummaryTab({super.key, required this.fx});

  @override
  Widget build(BuildContext context) {
    final id = fx.id;
    if (id == null) {
      return const InfoPanel(
          message: 'Summary is not available for this match.', icon: Icons.article_outlined);
    }
    final api = FootballApi();
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const SectionTitle('Highlights'),
        _Section(
          load: () => api.hubHighlights(id),
          loadingLabel: 'Loading highlights...',
          errorFallback: 'Could not load highlights.',
          emptyMessage: 'No official highlights yet.',
          emptyIcon: Icons.play_circle_outline,
          builder: (items) => Column(
            children: [for (final v in items) _VideoCard(video: v)],
          ),
        ),
        const SectionTitle('Match events'),
        _Section(
          load: () => api.hubEvents(id),
          loadingLabel: 'Loading events...',
          errorFallback: 'Could not load match events.',
          emptyMessage: 'Match events are not available yet.',
          emptyIcon: Icons.timeline,
          builder: (items) => Column(
            children: [for (final e in items) _EventRow(event: e)],
          ),
        ),
        const SectionTitle('Match statistics'),
        _Section(
          load: () => api.hubStatistics(id),
          loadingLabel: 'Loading statistics...',
          errorFallback: 'Could not load statistics.',
          emptyMessage: 'Match statistics are not available yet.',
          emptyIcon: Icons.bar_chart_outlined,
          builder: (items) => _StatsTable(teams: items),
        ),
      ],
    );
  }
}

/// Loads one part of the summary and shows loading, error, empty or content states.
class _Section extends StatefulWidget {
  final Future<List<dynamic>> Function() load;
  final String loadingLabel;
  final String errorFallback;
  final String emptyMessage;
  final IconData emptyIcon;
  final Widget Function(List<Map<String, dynamic>> items) builder;

  const _Section({
    required this.load,
    required this.loadingLabel,
    required this.errorFallback,
    required this.emptyMessage,
    required this.emptyIcon,
    required this.builder,
  });

  @override
  State<_Section> createState() => _SectionState();
}

class _SectionState extends State<_Section> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.load();
  }

  void _retry() {
    setState(() {
      _future = widget.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return LoadingPanel(label: widget.loadingLabel);
        }
        if (snap.hasError) {
          final err = snap.error;
          return ErrorPanel(
            message: err is ApiException ? err.message : widget.errorFallback,
            onRetry: _retry,
          );
        }
        final items = (snap.data ?? []).map((e) => asMap(e)).toList();
        if (items.isEmpty) {
          return InfoPanel(message: widget.emptyMessage, icon: widget.emptyIcon);
        }
        return widget.builder(items);
      },
    );
  }
}

class _VideoCard extends StatelessWidget {
  final Map<String, dynamic> video;
  const _VideoCard({required this.video});

  @override
  Widget build(BuildContext context) {
    final title = asText(video['title'], 'Highlights');
    final channel = asText(video['channel']);
    final thumb = asText(video['thumbnail']);
    final url = asText(video['url']);
    return InkWell(
      onTap: url.isEmpty ? null : () => _open(context, url),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: thumb.isEmpty
                    ? _thumbFallback()
                    : Image.network(
                        thumb,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) => _thumbFallback(),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Text(title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            if (channel.isNotEmpty)
              Text(channel, style: const TextStyle(color: MKCColors.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _thumbFallback() => Container(
        color: MKCColors.surfaceHigh,
        alignment: Alignment.center,
        child: const Icon(Icons.play_circle_outline, size: 48, color: MKCColors.muted),
      );

  // The video opens in the YouTube app or the browser. It is never played inside this app.
  Future<void> _open(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    final ok = uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this video.')),
      );
    }
  }
}

class _EventRow extends StatelessWidget {
  final Map<String, dynamic> event;
  const _EventRow({required this.event});

  @override
  Widget build(BuildContext context) {
    final time = asMap(event['time']);
    final extra = asText(time['extra']);
    final minute = "${asText(time['elapsed'], '-')}${extra.isEmpty ? '' : '+$extra'}'";
    final rawType = asText(event['type']);
    final type = rawType.toLowerCase();
    final detail = asText(event['detail']);
    final lowerDetail = detail.toLowerCase();
    final player = asText(asMap(event['player'])['name']);
    final assist = asText(asMap(event['assist'])['name']);
    final team = asText(asMap(event['team'])['name']);

    // Providers name types differently, so the check is by word, not exact match.
    Widget icon;
    String title;
    String sub;
    if (type.contains('var')) {
      icon = const Icon(Icons.tv_outlined, size: 18, color: MKCColors.muted);
      title = 'VAR check';
      sub = detail.isNotEmpty ? detail : rawType;
    } else if (type.contains('goal') || type == 'penalty') {
      icon = const Icon(Icons.sports_soccer, size: 18);
      final tag = lowerDetail.contains('own')
          ? ' (own goal)'
          : (type == 'penalty' || lowerDetail.contains('penalty') ? ' (penalty)' : '');
      title = '${player.isEmpty ? 'Goal' : player}$tag';
      sub = assist.isEmpty ? '' : 'Assist: $assist';
    } else if (type.contains('card')) {
      icon = _cardIcon(lowerDetail.isNotEmpty ? lowerDetail : type);
      title = player.isEmpty ? 'Card' : player;
      sub = detail.isNotEmpty ? detail : rawType;
    } else if (type.contains('subst')) {
      icon = const Icon(Icons.swap_vert, size: 18, color: MKCColors.muted);
      title = 'Substitution';
      sub = [
        if (player.isNotEmpty) 'On: $player',
        if (assist.isNotEmpty) 'Off: $assist',
      ].join(' • ');
    } else {
      icon = const Icon(Icons.circle, size: 8, color: MKCColors.muted);
      title = rawType.isEmpty ? 'Event' : rawType;
      sub = player;
    }
    final subtitle = [sub, team].where((s) => s.isNotEmpty).join(' • ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 44,
            child: Text(minute,
                style: const TextStyle(color: MKCColors.muted, fontWeight: FontWeight.w700)),
          ),
          SizedBox(width: 24, child: Center(child: icon)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                if (subtitle.isNotEmpty)
                  Text(subtitle, style: const TextStyle(color: MKCColors.muted, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // A small card shape, yellow or red.
  Widget _cardIcon(String detail) {
    final red = detail.contains('red');
    return Container(
      width: 11,
      height: 15,
      decoration: BoxDecoration(
        color: red ? MKCColors.live : MKCColors.warning,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _StatsTable extends StatelessWidget {
  final List<Map<String, dynamic>> teams;
  const _StatsTable({required this.teams});

  @override
  Widget build(BuildContext context) {
    if (teams.length < 2) {
      return const InfoPanel(
          message: 'Match statistics are not available yet.', icon: Icons.bar_chart_outlined);
    }
    final home = _values(teams[0]);
    final away = _values(teams[1]);
    final labels = <String>[...home.keys, ...away.keys.where((k) => !home.containsKey(k))];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(asText(asMap(teams[0]['team'])['name'], 'Home'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              Expanded(
                child: Text(asText(asMap(teams[1]['team'])['name'], 'Away'),
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const Divider(height: 16),
          for (final label in labels)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: Text(home[label] ?? '-',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  Expanded(
                    child: Text(label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: MKCColors.muted, fontSize: 13)),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text(away[label] ?? '-',
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // One team's statistics as label -> value text. Values are shown as the provider sends them.
  Map<String, String> _values(Map<String, dynamic> team) {
    final out = <String, String>{};
    for (final s in asList(team['statistics'])) {
      final item = asMap(s);
      final label = asText(item['type']);
      if (label.isNotEmpty) out[label] = asText(item['value'], '-');
    }
    return out;
  }
}
