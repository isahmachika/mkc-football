import 'package:flutter/material.dart';

import '../api.dart';
import '../helpers.dart';
import '../theme.dart';
import 'player_screen.dart';
import 'standings.dart';
import 'summary_tab.dart';

/// Match centre: header plus Preview, Lineup, Table and H2H tabs.
class MatchPage extends StatelessWidget {
  final Map<String, dynamic> fixture;
  const MatchPage({super.key, required this.fixture});

  @override
  Widget build(BuildContext context) {
    final f = Fx(fixture);
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(asText(f.league['name'], 'Match'),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          bottom: const TabBar(
            labelColor: MKCColors.text,
            unselectedLabelColor: MKCColors.muted,
            indicatorColor: MKCColors.text,
            tabs: [
              Tab(text: 'Preview'),
              Tab(text: 'Summary'),
              Tab(text: 'Lineup'),
              Tab(text: 'Table'),
              Tab(text: 'H2H'),
            ],
          ),
        ),
        body: Column(
          children: [
            _header(f),
            const Divider(height: 1),
            Expanded(
              child: TabBarView(
                children: [
                  PreviewTab(fx: f),
                  SummaryTab(fx: f),
                  LineupTab(fx: f),
                  TableTab(fx: f),
                  H2hTab(fx: f),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(Fx f) {
    final statusColour = f.live ? MKCColors.live : MKCColors.muted;
    final statusLabel = f.live ? "${f.elapsed ?? ''}'" : (f.finished ? 'Full time' : f.statusText);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(child: _team(asText(f.home['name']), asText(f.home['logo']))),
          Column(
            children: [
              Text(f.centreText,
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(statusLabel,
                  style: TextStyle(color: statusColour, fontWeight: FontWeight.w600)),
            ],
          ),
          Expanded(child: _team(asText(f.away['name']), asText(f.away['logo']))),
        ],
      ),
    );
  }

  Widget _team(String name, String logo) {
    return Column(
      children: [
        TeamLogo(url: logo, size: 56),
        const SizedBox(height: 8),
        Text(
          name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

// ---------------- Preview: team form ----------------

class PreviewTab extends StatefulWidget {
  final Fx fx;
  const PreviewTab({super.key, required this.fx});

  @override
  State<PreviewTab> createState() => _PreviewTabState();
}

class _PreviewTabState extends State<PreviewTab> {
  final FootballApi _api = FootballApi();
  late Future<List<List<dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<List<dynamic>>> _load() {
    final home = widget.fx.homeId;
    final away = widget.fx.awayId;
    if (home == null || away == null) {
      return Future.value(<List<dynamic>>[]);
    }
    return Future.wait<List<dynamic>>([
      _api.teamFixtures(home),
      _api.teamFixtures(away),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<List<dynamic>>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const LoadingPanel(label: 'Loading form...');
        }
        if (snap.hasError) {
          final err = snap.error;
          return ErrorPanel(
            message: err is ApiException ? err.message : 'Could not load form.',
            onRetry: () => setState(() { _future = _load(); }),
          );
        }
        final data = snap.data ?? <List<dynamic>>[];
        if (data.length < 2) {
          return const InfoPanel(
              message: 'Team form is not available for this match.',
              icon: Icons.insights_outlined);
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const SectionTitle('Team form'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                      child: _formColumn(
                          asText(widget.fx.home['name']), data[0], widget.fx.homeId)),
                  const SizedBox(width: 16),
                  Expanded(
                      child: _formColumn(
                          asText(widget.fx.away['name']), data[1], widget.fx.awayId)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _formColumn(String name, List<dynamic> fixtures, int? teamId) {
    final played = fixtures.map((e) => Fx(asMap(e))).where((f) => f.finished).toList()
      ..sort((a, b) => (b.date ?? DateTime(2000)).compareTo(a.date ?? DateTime(2000)));
    final last5 = played.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (last5.isEmpty)
          const Text('No recent matches',
              style: TextStyle(color: MKCColors.muted, fontSize: 12))
        else
          Wrap(children: [for (final f in last5) _formChip(f, teamId)]),
      ],
    );
  }

  Widget _formChip(Fx f, int? teamId) {
    final isHome = f.homeId == teamId;
    final mine = isHome ? f.homeGoals : f.awayGoals;
    final theirs = isHome ? f.awayGoals : f.homeGoals;
    var colour = MKCColors.muted;
    if (mine != null && theirs != null) {
      if (mine > theirs) {
        colour = MKCColors.accent;
      } else if (mine < theirs) {
        colour = MKCColors.live;
      }
    }
    return Container(
      margin: const EdgeInsets.only(right: 6, bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: colour, borderRadius: BorderRadius.circular(6)),
      child: Text(
        '${mine ?? '-'} - ${theirs ?? '-'}',
        style: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}

// ---------------- Lineup ----------------

class LineupTab extends StatefulWidget {
  final Fx fx;
  const LineupTab({super.key, required this.fx});

  @override
  State<LineupTab> createState() => _LineupTabState();
}

class _LineupTabState extends State<LineupTab> {
  final FootballApi _api = FootballApi();
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<dynamic>> _load() {
    final id = widget.fx.id;
    if (id == null) return Future.value(<dynamic>[]);
    return _api.hubLineups(id);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const LoadingPanel(label: 'Loading lineups...');
        }
        if (snap.hasError) {
          final err = snap.error;
          return ErrorPanel(
            message: err is ApiException ? err.message : 'Could not load lineups.',
            onRetry: () => setState(() { _future = _load(); }),
          );
        }
        final data = snap.data ?? [];
        if (data.isEmpty) {
          return const InfoPanel(
              message: 'Lineups are not out yet.', icon: Icons.sports_soccer_outlined);
        }

        final children = <Widget>[];
        for (var i = 0; i < data.length; i++) {
          final entry = asMap(data[i]);
          final team = asMap(entry['team']);
          final teamId = _teamIdFor(team, i);
          children.add(SectionTitle(
              '${asText(team['name'], 'Team')} • ${asText(entry['formation'], '-')}'));
          for (final p in asList(entry['startXI'])) {
            children.add(_playerRow(context, asMap(asMap(p)['player']), teamId));
          }
          children.add(const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text('Substitutes',
                style: TextStyle(color: MKCColors.muted, fontWeight: FontWeight.w700)),
          ));
          for (final p in asList(entry['substitutes'])) {
            children.add(_playerRow(context, asMap(asMap(p)['player']), teamId));
          }
        }
        return ListView(padding: const EdgeInsets.only(bottom: 24), children: children);
      },
    );
  }

  /// One lineup player. Tapping opens the player from the club squad, matched by name.
  Widget _playerRow(BuildContext context, Map<String, dynamic> player, int? teamId) {
    final name = asText(player['name'], 'Player');
    return InkWell(
      onTap: () => _openPlayer(context, teamId, name),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        child: Row(
          children: [
            SizedBox(
              width: 30,
              child: Text(asText(player['number'], '-'),
                  style: const TextStyle(color: MKCColors.muted, fontWeight: FontWeight.w700)),
            ),
            Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis)),
            Text(asText(player['pos']),
                style: const TextStyle(color: MKCColors.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  /// The club a lineup belongs to: matched by name first, then by order (home first).
  int? _teamIdFor(Map<String, dynamic> team, int index) {
    final name = asText(team['name']);
    if (_sameClub(name, asText(widget.fx.home['name']))) return widget.fx.homeId;
    if (_sameClub(name, asText(widget.fx.away['name']))) return widget.fx.awayId;
    if (index == 0) return widget.fx.homeId;
    if (index == 1) return widget.fx.awayId;
    return null;
  }

  static bool _sameClub(String lineupName, String fixtureName) {
    final a = lineupName.toLowerCase().trim();
    final b = fixtureName.toLowerCase().trim();
    if (a.isEmpty || b.isEmpty) return false;
    if (a == b) return true;
    return a.length >= 5 && b.length >= 5 && (a.contains(b) || b.contains(a));
  }

  /// Opens a lineup player from the club squad. Lineup ids come from other providers, so they are not used.
  Future<void> _openPlayer(BuildContext context, int? teamId, String name) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final id = teamId;
    if (id == null) {
      messenger.showSnackBar(const SnackBar(content: Text('This club page is not available.')));
      return;
    }
    try {
      final club = await _api.hubTeam(id);
      final squad = asList(club['squad']).map((p) => asMap(p)).toList();
      final found = _findPlayer(squad, name);
      if (found == null) {
        messenger.showSnackBar(
            const SnackBar(content: Text('This player is not in the club squad yet.')));
        return;
      }
      navigator.push(
        MaterialPageRoute(
          builder: (_) => PlayerScreen(player: found, teamName: asText(club['name'], '')),
        ),
      );
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Could not open this player.')));
    }
  }

  /// Exact name first, then a single squad member with the same last name.
  static Map<String, dynamic>? _findPlayer(List<Map<String, dynamic>> squad, String name) {
    final wanted = _nameKey(name);
    if (wanted.isEmpty) return null;
    for (final p in squad) {
      if (_nameKey(asText(p['name'])) == wanted) return p;
    }
    final last = _lastWord(name);
    if (last.isEmpty) return null;
    final sameSurname = squad.where((p) => _lastWord(asText(p['name'])) == last).toList();
    return sameSurname.length == 1 ? sameSurname.first : null;
  }

  static String _nameKey(String text) =>
      text.toLowerCase().replaceAll(RegExp(r'[^\p{L}]', unicode: true), '');

  static String _lastWord(String text) {
    final parts = text.toLowerCase().trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    return parts.last.replaceAll(RegExp(r'[^\p{L}]', unicode: true), '');
  }
}

// ---------------- Table ----------------

class TableTab extends StatelessWidget {
  final Fx fx;
  const TableTab({super.key, required this.fx});

  @override
  Widget build(BuildContext context) {
    final leagueId = fx.leagueId;
    if (leagueId == null) {
      return const InfoPanel(message: 'No table for this match.', icon: Icons.table_chart_outlined);
    }
    final highlight = <int>{};
    if (fx.homeId != null) highlight.add(fx.homeId!);
    if (fx.awayId != null) highlight.add(fx.awayId!);
    return LeagueTable(leagueId: leagueId, highlight: highlight);
  }
}

// ---------------- H2H ----------------

class H2hTab extends StatefulWidget {
  final Fx fx;
  const H2hTab({super.key, required this.fx});

  @override
  State<H2hTab> createState() => _H2hTabState();
}

class _H2hTabState extends State<H2hTab> {
  final FootballApi _api = FootballApi();
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<dynamic>> _load() {
    final id = widget.fx.id;
    if (id == null) return Future.value(<dynamic>[]);
    return _api.hubH2h(id);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const LoadingPanel(label: 'Loading meetings...');
        }
        if (snap.hasError) {
          final err = snap.error;
          return ErrorPanel(
            message: err is ApiException ? err.message : 'Could not load meetings.',
            onRetry: () => setState(() { _future = _load(); }),
          );
        }
        final meetings = (snap.data ?? []).map((e) => Fx(asMap(e))).toList()
          ..sort((a, b) => (b.date ?? DateTime(2000)).compareTo(a.date ?? DateTime(2000)));
        if (meetings.isEmpty) {
          return const InfoPanel(
              message: 'No previous meetings found.', icon: Icons.history);
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const SectionTitle('Previous meetings'),
            for (final m in meetings.take(10)) _meetingRow(m),
          ],
        );
      },
    );
  }

  Widget _meetingRow(Fx m) {
    final d = m.date;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            child: Text(d == null ? '' : shortDate(d),
                style: const TextStyle(color: MKCColors.muted, fontSize: 12)),
          ),
          Expanded(
              child: Text(asText(m.home['name']),
                  textAlign: TextAlign.end, maxLines: 1, overflow: TextOverflow.ellipsis)),
          SizedBox(
            width: 64,
            child: Text('${m.homeGoals ?? '-'} - ${m.awayGoals ?? '-'}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
          Expanded(
              child: Text(asText(m.away['name']),
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
