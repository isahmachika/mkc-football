import 'package:flutter/material.dart';

import '../api.dart';
import '../app_state.dart';
import '../config.dart';
import '../helpers.dart';
import '../theme.dart';

/// Quick Setup: welcome, pick clubs, pick leagues, then start.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final FootballApi _api = FootballApi();
  int _step = 0;
  late Future<List<TeamInfo>> _teams;

  @override
  void initState() {
    super.initState();
    // All leagues start selected, as in the reference screens.
    for (final l in popularLeagues) {
      appState.followedLeagues.add(l.id);
    }
    _teams = _loadTeams();
  }

  Future<List<dynamic>> _safeDay(DateTime d) async {
    try {
      return await _api.matchesOnDate(apiDate(d));
    } catch (_) {
      return <dynamic>[];
    }
  }

  /// Clubs from yesterday, today and tomorrow's fixtures.
  Future<List<TeamInfo>> _loadTeams() async {
    final now = DateTime.now();
    final lists = await Future.wait<List<dynamic>>([
      _safeDay(now.subtract(const Duration(days: 1))),
      _safeDay(now),
      _safeDay(now.add(const Duration(days: 1))),
    ]);
    final teams = <int, TeamInfo>{};
    for (final list in lists) {
      for (final item in list) {
        final f = Fx(asMap(item));
        for (final side in [f.home, f.away]) {
          final id = asInt(side['id']);
          if (id != null && !teams.containsKey(id)) {
            teams[id] = TeamInfo(
              id: id,
              name: asText(side['name'], 'Team'),
              logo: asText(side['logo']),
            );
          }
        }
      }
    }
    return teams.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: appState,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.all(20),
            child: _page(),
          ),
        ),
      ),
    );
  }

  Widget _page() {
    switch (_step) {
      case 0:
        return _welcome();
      case 1:
        return _teamsPage();
      case 2:
        return _leaguesPage();
      default:
        return _donePage();
    }
  }

  Widget _progress() {
    return Row(
      children: List.generate(
        4,
        (i) => Expanded(
          child: Container(
            margin: const EdgeInsets.only(right: 6),
            height: 4,
            color: i <= _step ? MKCColors.text : MKCColors.surfaceHigh,
          ),
        ),
      ),
    );
  }

  Widget _navRow({required VoidCallback onBack, required VoidCallback onNext, String nextLabel = 'Next'}) {
    return Row(
      children: [
        TextButton(
          onPressed: onBack,
          child: const Text('Back', style: TextStyle(color: MKCColors.text)),
        ),
        const Spacer(),
        FilledButton(onPressed: onNext, child: Text(nextLabel)),
      ],
    );
  }

  Widget _welcome() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Spacer(),
        const Text('MKC',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                color: MKCColors.accent)),
        const SizedBox(height: 10),
        const Text('Football is better\nwith MKC',
            style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900, height: 1.1)),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => setState(() { _step = 1; }),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Quick Setup'),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward, size: 18),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _teamsPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _progress(),
        const SizedBox(height: 16),
        const Text('Follow teams',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        const Text('Pick the clubs you want to see first.',
            style: TextStyle(color: MKCColors.muted)),
        const SizedBox(height: 12),
        Expanded(
          child: FutureBuilder<List<TeamInfo>>(
            future: _teams,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const LoadingPanel(label: 'Loading clubs...');
              }
              final teams = snap.data ?? <TeamInfo>[];
              if (teams.isEmpty) {
                return const InfoPanel(
                    message: 'No clubs found right now. You can follow clubs later.',
                    icon: Icons.shield_outlined);
              }
              return GridView.count(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.9,
                children: [for (final t in teams) _teamTile(t)],
              );
            },
          ),
        ),
        _navRow(
          onBack: () => setState(() { _step = 0; }),
          onNext: () => setState(() { _step = 2; }),
        ),
      ],
    );
  }

  Widget _teamTile(TeamInfo t) {
    final on = appState.isFollowing(t.id);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => appState.toggleTeam(t),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: on ? MKCColors.text : MKCColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TeamLogo(url: t.logo, size: 40),
            const SizedBox(height: 6),
            Text(
              t.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: on ? Colors.white : MKCColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _leaguesPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _progress(),
        const SizedBox(height: 16),
        const Text('Follow leagues',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        Expanded(
          child: ListView(
            children: [
              for (final l in popularLeagues)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: MKCColors.text,
                  title: Text(l.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(l.country, style: const TextStyle(color: MKCColors.muted)),
                  value: appState.followedLeagues.contains(l.id),
                  onChanged: (_) => appState.toggleLeague(l.id),
                ),
            ],
          ),
        ),
        _navRow(
          onBack: () => setState(() { _step = 1; }),
          onNext: () => setState(() { _step = 3; }),
        ),
      ],
    );
  }

  Widget _donePage() {
    return Column(
      children: [
        const Spacer(),
        const Icon(Icons.check_circle, size: 72, color: MKCColors.accent),
        const SizedBox(height: 16),
        const Text("You're all set",
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text('${appState.followedTeams.length} clubs and ${appState.followedLeagues.length} leagues followed.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: MKCColors.muted)),
        const Spacer(),
        _navRow(
          onBack: () => setState(() { _step = 2; }),
          onNext: () => appState.finishOnboarding(),
          nextLabel: 'Start',
        ),
      ],
    );
  }
}
