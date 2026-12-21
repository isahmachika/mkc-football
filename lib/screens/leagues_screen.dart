import 'package:flutter/material.dart';

import '../config.dart';
import '../helpers.dart';
import '../theme.dart';
import 'standings.dart';

class LeaguesScreen extends StatefulWidget {
  const LeaguesScreen({super.key});

  @override
  State<LeaguesScreen> createState() => _LeaguesScreenState();
}

class _LeaguesScreenState extends State<LeaguesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase();
    final shown = popularLeagues
        .where((l) =>
            l.name.toLowerCase().contains(q) || l.country.toLowerCase().contains(q))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leagues', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: (value) => setState(() { _query = value.trim(); }),
              decoration: InputDecoration(
                hintText: 'Find leagues',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: MKCColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                const SectionTitle('Popular leagues'),
                if (shown.isEmpty)
                  const InfoPanel(message: 'No league matches your search.', icon: Icons.search_off),
                for (final l in shown)
                  ListTile(
                    title: Text(l.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(l.country,
                        style: const TextStyle(color: MKCColors.muted)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => LeagueStandingsScreen(league: l)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
