import 'package:flutter/material.dart';

import '../api.dart';
import '../app_state.dart';
import '../config.dart';
import '../helpers.dart';
import '../theme.dart';

/// Turns the standings response into groups of rows.
List<List<Map<String, dynamic>>> standingGroups(List<dynamic> response) {
  final groups = <List<Map<String, dynamic>>>[];
  for (final item in response) {
    final league = asMap(asMap(item)['league']);
    for (final group in asList(league['standings'])) {
      groups.add(asList(group).map((row) => asMap(row)).toList());
    }
  }
  return groups;
}

/// League table. Teams in [highlight] are shaded.
class LeagueTable extends StatefulWidget {
  final int leagueId;
  final Set<int> highlight;
  const LeagueTable({super.key, required this.leagueId, this.highlight = const <int>{}});

  @override
  State<LeagueTable> createState() => _LeagueTableState();
}

class _LeagueTableState extends State<LeagueTable> {
  final FootballApi _api = FootballApi();
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<dynamic>> _load() =>
      _api.standings(widget.leagueId, AppConfig.season);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const LoadingPanel(label: 'Loading table...');
        }
        if (snap.hasError) {
          final err = snap.error;
          return ErrorPanel(
            message: err is ApiException ? err.message : 'Could not load the table.',
            onRetry: () => setState(() { _future = _load(); }),
          );
        }
        final groups = standingGroups(snap.data ?? []);
        if (groups.isEmpty) {
          return const InfoPanel(
              message: 'No table is available for this league yet.',
              icon: Icons.table_chart_outlined);
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            for (var i = 0; i < groups.length; i++) ...[
              if (groups.length > 1) SectionTitle('Group ${i + 1}'),
              _tableHeader(),
              for (final row in groups[i]) _tableRow(row),
            ],
          ],
        );
      },
    );
  }

  Widget _tableHeader() {
    Widget head(String text) => SizedBox(
          width: 26,
          child: Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: MKCColors.muted, fontSize: 12)),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          head('#'),
          const SizedBox(width: 26),
          const Expanded(
              child: Text('Team',
                  style: TextStyle(color: MKCColors.muted, fontSize: 12))),
          head('P'),
          head('W'),
          head('D'),
          head('L'),
          head('GD'),
          head('Pts'),
        ],
      ),
    );
  }

  Widget _tableRow(Map<String, dynamic> row) {
    final team = asMap(row['team']);
    final all = asMap(row['all']);
    final teamId = asInt(team['id']);
    final highlighted = teamId != null && widget.highlight.contains(teamId);
    return Container(
      color: highlighted ? MKCColors.surfaceHigh : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text(asText(row['rank'], '-'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
          ),
          const SizedBox(width: 8),
          TeamLogo(url: asText(team['logo']), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              asText(team['name']),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: highlighted ? FontWeight.w900 : FontWeight.w500),
            ),
          ),
          _cell(asText(all['played'], '0')),
          _cell(asText(all['win'], '0')),
          _cell(asText(all['draw'], '0')),
          _cell(asText(all['lose'], '0')),
          _cell(asText(row['goalsDiff'], '0')),
          _cell(asText(row['points'], '0'), bold: true),
        ],
      ),
    );
  }

  Widget _cell(String text, {bool bold = false}) {
    return SizedBox(
      width: 26,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
            fontSize: 12, fontWeight: bold ? FontWeight.w900 : FontWeight.w500),
      ),
    );
  }
}

/// Full table for one league, with a follow star in the header.
class LeagueStandingsScreen extends StatelessWidget {
  final LeagueInfo league;
  const LeagueStandingsScreen({super.key, required this.league});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(league.name),
        actions: [
          ListenableBuilder(
            listenable: appState,
            builder: (context, _) {
              final on = appState.followedLeagues.contains(league.id);
              return IconButton(
                icon: Icon(on ? Icons.star : Icons.star_border),
                tooltip: on ? 'Unfollow league' : 'Follow league',
                onPressed: () => appState.toggleLeague(league.id),
              );
            },
          ),
        ],
      ),
      body: LeagueTable(leagueId: league.id),
    );
  }
}
