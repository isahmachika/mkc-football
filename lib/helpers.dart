import 'package:flutter/material.dart';

import 'theme.dart';

Map<String, dynamic> asMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<dynamic> asList(dynamic value) => value is List ? value : <dynamic>[];

String asText(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  final text = value.toString();
  return text.isEmpty ? fallback : text;
}

int? asInt(dynamic value) => value is int ? value : int.tryParse(asText(value));

const List<String> _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];

/// Date as the API expects it, for example 2026-12-13.
String apiDate(DateTime d) {
  final month = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$month-$day';
}

/// Date for the date strip, for example Fri, Dec 11.
String shortDate(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}';

/// Time, for example 4:00 PM.
String clock(DateTime d) {
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  final period = d.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $period';
}

/// Wraps one fixture from the API and gives easy access to its parts.
class Fx {
  final Map<String, dynamic> raw;
  Fx(this.raw);

  Map<String, dynamic> get _fixture => asMap(raw['fixture']);
  Map<String, dynamic> get _status => asMap(_fixture['status']);
  Map<String, dynamic> get _goals => asMap(raw['goals']);
  Map<String, dynamic> get league => asMap(raw['league']);
  Map<String, dynamic> get home => asMap(asMap(raw['teams'])['home']);
  Map<String, dynamic> get away => asMap(asMap(raw['teams'])['away']);

  int? get id => asInt(_fixture['id']);
  String get status => asText(_status['short']);
  int? get elapsed => asInt(_status['elapsed']);
  DateTime? get date => DateTime.tryParse(asText(_fixture['date']))?.toLocal();
  int? get homeId => asInt(home['id']);
  int? get awayId => asInt(away['id']);
  int? get leagueId => asInt(league['id']);
  int? get homeGoals => asInt(_goals['home']);
  int? get awayGoals => asInt(_goals['away']);

  bool get finished => const ['FT', 'AET', 'PEN'].contains(status);
  bool get live => const ['1H', '2H', 'HT', 'ET', 'BT', 'P', 'LIVE', 'INT'].contains(status);

  /// Left column: minute when live, FT when finished, time when not started.
  String get statusText {
    if (live) return "${elapsed ?? ''}'";
    if (finished) return 'FT';
    final d = date;
    return d == null ? '' : clock(d);
  }

  /// Centre: score when played, time when not started.
  String get centreText {
    if (live || finished) return '${homeGoals ?? '-'} - ${awayGoals ?? '-'}';
    final d = date;
    return d == null ? 'vs' : clock(d);
  }
}

class TeamLogo extends StatelessWidget {
  final String url;
  final double size;
  const TeamLogo({super.key, required this.url, this.size = 24});

  @override
  Widget build(BuildContext context) {
    Widget fallback() =>
        Icon(Icons.shield_outlined, size: size, color: MKCColors.muted);
    // Football-data.org crests stay hidden until permission is confirmed (their terms, section 9.2).
    if (url.isEmpty || url.contains('football-data.org')) return fallback();
    return Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stack) => fallback(),
    );
  }
}

class LoadingPanel extends StatelessWidget {
  final String label;
  const LoadingPanel({super.key, this.label = 'Loading...'});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: MKCColors.text),
          const SizedBox(height: 12),
          Text(label, style: const TextStyle(color: MKCColors.muted)),
        ],
      ),
    );
  }
}

class InfoPanel extends StatelessWidget {
  final String message;
  final IconData icon;
  const InfoPanel({super.key, required this.message, this.icon = Icons.info_outline});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: MKCColors.muted),
          const SizedBox(height: 10),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: MKCColors.muted)),
        ],
      ),
    );
  }
}

class ErrorPanel extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorPanel({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off_outlined, size: 40, color: MKCColors.muted),
          const SizedBox(height: 10),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: MKCColors.muted)),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(text,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
    );
  }
}
