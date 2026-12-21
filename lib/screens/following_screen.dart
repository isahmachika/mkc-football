import 'package:flutter/material.dart';

import '../app_state.dart';
import '../helpers.dart';
import '../theme.dart';

const List<Color> _cardColours = [
  Color(0xFF1E5BD8),
  Color(0xFFB3122E),
  Color(0xFF1A9E5C),
  Color(0xFF6B3FA0),
  Color(0xFF0B0B0B),
  Color(0xFFE07B00),
];

class FollowingScreen extends StatelessWidget {
  const FollowingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Following', style: TextStyle(fontWeight: FontWeight.w900)),
          bottom: const TabBar(
            labelColor: MKCColors.text,
            unselectedLabelColor: MKCColors.muted,
            indicatorColor: MKCColors.text,
            tabs: [Tab(text: 'Teams'), Tab(text: 'Players')],
          ),
        ),
        body: const TabBarView(children: [_TeamsTab(), _PlayersTab()]),
      ),
    );
  }
}

class _TeamsTab extends StatelessWidget {
  const _TeamsTab();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final teams = appState.followedTeams.values.toList();
        if (teams.isEmpty) {
          return const InfoPanel(
            message: 'You are not following any teams yet.\nFollow clubs during setup or from a match.',
            icon: Icons.star_border,
          );
        }
        return GridView.count(
          padding: const EdgeInsets.all(12),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.1,
          children: [for (final t in teams) _teamCard(t)],
        );
      },
    );
  }

  Widget _teamCard(TeamInfo t) {
    final colour = _cardColours[t.id % _cardColours.length];
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: colour, borderRadius: BorderRadius.circular(16)),
      child: Stack(
        children: [
          Align(
            alignment: Alignment.topRight,
            child: IconButton(
              icon: const Icon(Icons.star, color: Colors.white),
              tooltip: 'Unfollow',
              onPressed: () => appState.toggleTeam(t),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: TeamLogo(url: t.logo, size: 40),
                ),
                const SizedBox(height: 10),
                Text(
                  t.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayersTab extends StatelessWidget {
  const _PlayersTab();

  @override
  Widget build(BuildContext context) {
    return const InfoPanel(
      message: 'Players you follow will show here.\nPlayer following is not built yet.',
      icon: Icons.person_outline,
    );
  }
}
