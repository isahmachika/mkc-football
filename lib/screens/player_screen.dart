import 'package:flutter/material.dart';

import '../helpers.dart';
import '../theme.dart';

/// Player page, built from the club squad (football-data.org).
/// Goals, assists and ratings are not connected yet, so no numbers are shown for them.
class PlayerScreen extends StatelessWidget {
  final Map<String, dynamic> player;
  final String teamName;
  const PlayerScreen({super.key, required this.player, required this.teamName});

  static int _ageOn(DateTime today, DateTime born) {
    var age = today.year - born.year;
    final birthdayPassed =
        today.month > born.month || (today.month == born.month && today.day >= born.day);
    if (!birthdayPassed) age -= 1;
    return age;
  }

  @override
  Widget build(BuildContext context) {
    final name = asText(player['name'], 'Player');
    final born = DateTime.tryParse(asText(player['dateOfBirth']));
    return Scaffold(
      appBar: AppBar(
        title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Column(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: MKCColors.surface,
                child: Text(asText(player['shirtNumber'], '-'),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(height: 10),
              Text(name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(teamName, style: const TextStyle(color: MKCColors.muted)),
            ],
          ),
          const SizedBox(height: 14),
          _row('Position', asText(player['position'], 'Not available')),
          _row('Shirt number', asText(player['shirtNumber'], 'Not available')),
          _row('Nationality', asText(player['nationality'], 'Not available')),
          _row('Date of birth', asText(player['dateOfBirth'], 'Not available')),
          _row('Age', born == null ? 'Not available' : '${_ageOn(DateTime.now(), born)}'),
          _row('Goals, assists, ratings', 'Not connected yet'),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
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
}
