import 'package:flutter/material.dart';

import '../api.dart';
import '../helpers.dart';
import '../theme.dart';
import 'player_screen.dart';

/// Club page: details, coach and squad from football-data.org, through the hub.
class TeamScreen extends StatefulWidget {
  final int teamId;
  final String teamName;
  const TeamScreen({super.key, required this.teamId, required this.teamName});

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  static const List<String> _order = [
    'Goalkeepers',
    'Defenders',
    'Midfielders',
    'Forwards',
    'Other',
  ];

  final FootballApi _api = FootballApi();
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _api.hubTeam(widget.teamId);
  }

  void _reload() {
    setState(() {
      _future = _api.hubTeam(widget.teamId);
    });
  }

  /// Turns football-data.org positions (Goalkeeper, Defence, Midfield, Offence) into groups.
  static String _groupOf(String position) {
    final p = position.toLowerCase();
    if (p.contains('goal')) return 'Goalkeepers';
    if (p.contains('defen')) return 'Defenders';
    if (p.contains('midfield')) return 'Midfielders';
    if (p.contains('offen') ||
        p.contains('forward') ||
        p.contains('striker') ||
        p.contains('attack') ||
        p.contains('winger')) {
      return 'Forwards';
    }
    return 'Other';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.teamName, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const LoadingPanel(label: 'Loading club...');
          }
          if (snap.hasError) {
            final err = snap.error;
            return ErrorPanel(
              message: err is ApiException ? err.message : 'Could not load this club.',
              onRetry: _reload,
            );
          }
          return _content(asMap(snap.data));
        },
      ),
    );
  }

  Widget _content(Map<String, dynamic> team) {
    final coach = asMap(team['coach']);
    final squad = asList(team['squad']).map((p) => asMap(p)).toList();
    final clubName = asText(team['name'], widget.teamName);

    final groups = <String, List<Map<String, dynamic>>>{};
    for (final p in squad) {
      groups.putIfAbsent(_groupOf(asText(p['position'])), () => <Map<String, dynamic>>[]).add(p);
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(clubName,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        ),
        _infoRow('Founded', asText(team['founded'], 'Not available')),
        _infoRow('Stadium', asText(team['venue'], 'Not available')),
        _infoRow('Country', asText(team['area'], 'Not available')),
        _infoRow('Club colours', asText(team['clubColors'], 'Not available')),
        _infoRow('Coach', asText(coach['name'], 'Not available')),
        const SectionTitle('Squad'),
        if (squad.isEmpty)
          const InfoPanel(message: 'No squad list yet.', icon: Icons.groups_outlined),
        for (final label in _order)
          if ((groups[label] ?? const <Map<String, dynamic>>[]).isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Text(label,
                  style: const TextStyle(color: MKCColors.muted, fontWeight: FontWeight.w700)),
            ),
            for (final p in groups[label]!) _playerTile(p, clubName),
          ],
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: MKCColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: MKCColors.muted))),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.end,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _playerTile(Map<String, dynamic> p, String clubName) {
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PlayerScreen(player: p, teamName: clubName)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 30,
              child: Text(asText(p['shirtNumber'], '-'),
                  style: const TextStyle(color: MKCColors.muted, fontWeight: FontWeight.w700)),
            ),
            Expanded(
              child: Text(asText(p['name'], 'Player'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            Text(asText(p['nationality'], ''),
                style: const TextStyle(color: MKCColors.muted, fontSize: 12)),
            const Icon(Icons.chevron_right, color: MKCColors.muted, size: 20),
          ],
        ),
      ),
    );
  }
}
