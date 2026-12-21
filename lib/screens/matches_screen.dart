import 'package:flutter/material.dart';

import '../api.dart';
import '../helpers.dart';
import '../theme.dart';
import 'match_page.dart';
import 'team_screen.dart';

/// Date strip (7 days) and matches grouped by league, like the reference screens.
class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  static const int _todayIndex = 3;
  final FootballApi _api = FootballApi();
  final DateTime _now = DateTime.now();
  int _selected = _todayIndex;
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  DateTime _dayAt(int index) => DateTime(_now.year, _now.month, _now.day)
      .add(Duration(days: index - _todayIndex));

  Future<List<dynamic>> _load() => _api.matchesOnDate(apiDate(_dayAt(_selected)));

  void _reload() => setState(() { _future = _load(); });

  void _select(int index) {
    setState(() {
      _selected = index;
      _future = _load();
    });
  }

  String _label(int index) {
    if (index == _todayIndex - 1) return 'Yesterday';
    if (index == _todayIndex) return 'Today';
    if (index == _todayIndex + 1) return 'Tomorrow';
    return shortDate(_dayAt(index));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Matches', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _reload,
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 7,
              itemBuilder: (context, i) => _dayChip(i),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                final next = _load();
                setState(() { _future = next; });
                try {
                  await next;
                } catch (_) {
                  // The error is shown by the list itself.
                }
              },
              child: FutureBuilder<List<dynamic>>(
                future: _future,
                builder: (context, snap) => _body(context, snap),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayChip(int index) {
    final selected = index == _selected;
    return InkWell(
      onTap: () => _select(index),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _label(index),
              style: TextStyle(
                color: selected ? MKCColors.text : MKCColors.muted,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              height: 3,
              width: 36,
              decoration: BoxDecoration(
                color: selected ? MKCColors.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AsyncSnapshot<List<dynamic>> snap) {
    if (snap.connectionState != ConnectionState.done) {
      return ListView(children: const [
        SizedBox(height: 120),
        LoadingPanel(label: 'Loading matches...'),
      ]);
    }
    if (snap.hasError) {
      final err = snap.error;
      return ListView(children: [
        const SizedBox(height: 80),
        ErrorPanel(
          message: err is ApiException ? err.message : 'Could not load matches.',
          onRetry: _reload,
        ),
      ]);
    }

    final fixtures = (snap.data ?? []).map((e) => Fx(asMap(e))).toList();
    if (fixtures.isEmpty) {
      return ListView(children: const [
        SizedBox(height: 80),
        InfoPanel(message: 'No matches on this day.', icon: Icons.event_busy),
      ]);
    }

    // Group by league, keeping the order the API gives.
    final groups = <int, List<Fx>>{};
    for (final f in fixtures) {
      groups.putIfAbsent(f.leagueId ?? 0, () => <Fx>[]).add(f);
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        for (final group in groups.values) ...[
          _leagueHeader(group.first),
          for (final f in group) _matchRow(context, f),
        ],
      ],
    );
  }

  Widget _leagueHeader(Fx f) {
    return Container(
      color: MKCColors.surface,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          TeamLogo(url: asText(f.league['logo']), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${asText(f.league['country'])} - ${asText(f.league['name'])}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const Icon(Icons.keyboard_arrow_up, size: 20),
        ],
      ),
    );
  }

  /// Opens the club page. Nothing happens when the id is missing.
  void _openTeam(BuildContext context, int? teamId, String name) {
    final id = teamId;
    if (id == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TeamScreen(teamId: id, teamName: name)),
    );
  }

  Widget _matchRow(BuildContext context, Fx f) {
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => MatchPage(fixture: f.raw)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 52,
              child: Text(
                f.statusText,
                style: TextStyle(
                  color: f.live ? MKCColors.live : MKCColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: InkWell(
                      onTap: () => _openTeam(context, f.homeId, asText(f.home['name'])),
                      child: Text(
                        asText(f.home['name']),
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TeamLogo(url: asText(f.home['logo']), size: 22),
                ],
              ),
            ),
            SizedBox(
              width: 72,
              child: Text(
                f.centreText,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  TeamLogo(url: asText(f.away['logo']), size: 22),
                  const SizedBox(width: 8),
                  Flexible(
                    child: InkWell(
                      onTap: () => _openTeam(context, f.awayId, asText(f.away['name'])),
                      child: Text(
                        asText(f.away['name']),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
