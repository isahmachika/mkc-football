import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'helpers.dart';

/// Error with a message that is safe to show to the user.
class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => message;
}

/// Talks only to the Supabase Edge Function. The API key stays on the server.
class FootballApi {
  Map<String, String> get _headers => {
        'apikey': AppConfig.publishableKey,
        'Authorization': 'Bearer ${AppConfig.publishableKey}',
      };

  Future<List<dynamic>> _get(String query) async {
    http.Response response;
    try {
      response = await http
          .get(Uri.parse('${AppConfig.footballFunctionUrl}?$query'), headers: _headers)
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const ApiException('The request timed out. Check your connection.');
    } catch (_) {
      throw const ApiException('No connection to the server.');
    }

    dynamic body;
    try {
      body = jsonDecode(response.body);
    } catch (_) {
      body = null;
    }

    if (response.statusCode != 200) {
      throw ApiException(_errorText(body) ?? 'Server error (${response.statusCode}).');
    }

    // API-Football can return 200 with an error, for example when the daily quota is used.
    final error = _errorText(body);
    final list = body is Map ? asList(body['response']) : <dynamic>[];
    if (error != null && list.isEmpty) {
      throw ApiException(error);
    }
    return list;
  }

  String? _errorText(dynamic body) {
    if (body is! Map) return null;
    final errors = body['errors'];
    if (errors is Map && errors.isNotEmpty) return errors.values.first.toString();
    if (errors is List && errors.isNotEmpty) return errors.first.toString();
    if (body['error'] != null) return body['error'].toString();
    return null;
  }

  /// All matches on one day. [date] looks like 2026-12-13.
  Future<List<dynamic>> matchesOnDate(String date) => _get(
      'action=date&date=${Uri.encodeQueryComponent(date)}&tz=${Uri.encodeQueryComponent(AppConfig.timezone)}');

  /// Recent matches of one team, used for team form.
  Future<List<dynamic>> teamFixtures(int teamId, {int last = 5}) =>
      _get('action=team_fixtures&team=$teamId&last=$last');

  /// Starting XI and substitutes for one match.
  Future<List<dynamic>> lineups(int fixtureId) => _get('action=lineups&fixture=$fixtureId');

  /// League table. The response holds one or more groups.
  Future<List<dynamic>> standings(int league, int season) =>
      _get('action=standings&league=$league&season=$season');

  /// Previous meetings of two teams.
  Future<List<dynamic>> headToHead(int teamA, int teamB) => _get('action=h2h&h2h=$teamA-$teamB');

  /// Player profile for one season.
  Future<List<dynamic>> playerProfile(int playerId, int season) =>
      _get('action=player&id=$playerId&season=$season');

  /// Latest headlines from the server (BBC Sport). Each item has title, link, published and image.
  Future<List<Map<String, dynamic>>> news() async {
    final http.Response response;
    try {
      response = await http
          .get(Uri.parse('${AppConfig.footballFunctionUrl}?action=news'), headers: _headers)
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      throw const ApiException('News could not be loaded. Check your connection.');
    }
    dynamic body;
    try {
      body = jsonDecode(response.body);
    } catch (_) {
      body = null;
    }
    if (response.statusCode != 200) {
      throw ApiException(_errorText(body) ?? 'News is not available right now.');
    }
    return asList(asMap(body)['items']).map((e) => asMap(e)).toList();
  }

  /// Trophies won by a player.
  Future<List<dynamic>> playerTrophies(int playerId) => _get('action=trophies&player=$playerId');

  /// Calls football-hub. These features need a signed-in user. The football keys stay on the server.
  Future<Map<String, dynamic>> _hubRequest(String query, {String? baseUrl}) async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      throw const ApiException('Sign in with Google to see match and club details.');
    }
    http.Response response;
    try {
      response = await http
          .get(
            Uri.parse('${baseUrl ?? AppConfig.hubFunctionUrl}?$query'),
            headers: {
              'apikey': AppConfig.publishableKey,
              'Authorization': 'Bearer ${session.accessToken}',
            },
          )
          .timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw const ApiException('The request timed out. Check your connection.');
    } catch (_) {
      throw const ApiException('No connection to the server.');
    }

    if (response.statusCode == 401) {
      throw const ApiException('Your sign-in has expired. Please sign in again.');
    }

    dynamic body;
    try {
      body = jsonDecode(response.body);
    } catch (_) {
      body = null;
    }
    final map = asMap(body);
    final error = _errorText(body);
    if (error != null && asList(map['response']).isEmpty) throw ApiException(error);
    if (response.statusCode != 200) {
      throw ApiException('Server error (${response.statusCode}).');
    }
    return map;
  }

  /// Starting XI, substitutes and formation. [fixtureId] is the football-data.org match id.
  Future<List<dynamic>> hubLineups(int fixtureId) async =>
      asList((await _hubRequest('action=lineups&fixture=$fixtureId&src=fd'))['response']);

  /// Goals, cards and substitutions for one match.
  Future<List<dynamic>> hubEvents(int fixtureId) async =>
      asList((await _hubRequest('action=events&fixture=$fixtureId&src=fd'))['response']);

  /// Match statistics, one entry per team (home first).
  Future<List<dynamic>> hubStatistics(int fixtureId) async =>
      asList((await _hubRequest('action=statistics&fixture=$fixtureId&src=fd'))['response']);

  /// Previous meetings of the two teams in this match.
  Future<List<dynamic>> hubH2h(int fixtureId) async =>
      asList((await _hubRequest('action=h2h&fixture=$fixtureId&src=fd'))['response']);

  /// Official highlight videos from YouTube. Each item has title, url, thumbnail and channel.
  Future<List<dynamic>> hubHighlights(int fixtureId) async =>
      asList((await _hubRequest('action=highlights&fixture=$fixtureId&src=fd'))['response']);

  /// One club with its coach and current squad. [teamId] is the football-data.org team id.
  Future<Map<String, dynamic>> hubTeam(int teamId) async {
    final list = asList(
        (await _hubRequest('action=team&team=$teamId', baseUrl: AppConfig.clubFunctionUrl))['response']);
    if (list.isEmpty) throw const ApiException('Club details are not available right now.');
    return asMap(list.first);
  }
}
