import 'package:flutter/foundation.dart';

class TeamInfo {
  final int id;
  final String name;
  final String logo;
  const TeamInfo({required this.id, required this.name, required this.logo});
}

/// Choices made while the app is open. They are not saved between launches yet.
class AppState extends ChangeNotifier {
  bool onboardingDone = false;
  final Map<int, TeamInfo> followedTeams = {};
  final Set<int> followedLeagues = {};

  bool isFollowing(int teamId) => followedTeams.containsKey(teamId);

  void toggleTeam(TeamInfo team) {
    if (followedTeams.containsKey(team.id)) {
      followedTeams.remove(team.id);
    } else {
      followedTeams[team.id] = team;
    }
    notifyListeners();
  }

  void toggleLeague(int leagueId) {
    if (followedLeagues.contains(leagueId)) {
      followedLeagues.remove(leagueId);
    } else {
      followedLeagues.add(leagueId);
    }
    notifyListeners();
  }

  void finishOnboarding() {
    onboardingDone = true;
    notifyListeners();
  }
}

final AppState appState = AppState();
