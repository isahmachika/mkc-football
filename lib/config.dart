/// App settings. The publishable key is safe to keep in the app.
/// The API-Football secret stays on the Supabase server.
class AppConfig {
  static const String supabaseUrl = 'https://xiinigsbxnyzlxguamtf.supabase.co';
  static const String footballFunctionUrl = '$supabaseUrl/functions/v1/football-api-';
  // New match-centre function. It needs a signed-in user and keeps every football key on the server.
  static const String hubFunctionUrl = '$supabaseUrl/functions/v1/football-hub';
  // Club page function (squad and coach). It needs a signed-in user, like the hub.
  static const String clubFunctionUrl = '$supabaseUrl/functions/v1/football-club';
  static const String publishableKey = 'sb_publishable_McFZQshldn9twjPICBPSBg_iAlultzE';
  static const int season = 2026;
  static const String timezone = 'Africa/Lagos';
}

class LeagueInfo {
  final int id;
  final String name;
  final String country;
  const LeagueInfo(this.id, this.name, this.country);
}

const List<LeagueInfo> popularLeagues = [
  LeagueInfo(39, 'Premier League', 'England'),
  LeagueInfo(140, 'La Liga', 'Spain'),
  LeagueInfo(78, 'Bundesliga', 'Germany'),
  LeagueInfo(135, 'Serie A', 'Italy'),
  LeagueInfo(61, 'Ligue 1', 'France'),
  LeagueInfo(2, 'Champions League', 'Europe'),
];
