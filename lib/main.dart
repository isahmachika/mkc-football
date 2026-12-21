import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_state.dart';
import 'config.dart';
import 'screens/following_screen.dart';
import 'screens/leagues_screen.dart';
import 'screens/matches_screen.dart';
import 'screens/more_screen.dart';
import 'screens/news_screen.dart';
import 'screens/onboarding_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.publishableKey,
  );
  runApp(const MKCApp());
}

class MKCApp extends StatelessWidget {
  const MKCApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MKC Football',
      debugShowCheckedModeBanner: false,
      theme: mkcTheme(),
      home: const StartPage(),
      // The Google login callback arrives as a route like "/?code=...".
      // Send every route to the start page instead of crashing.
      onGenerateRoute: (settings) =>
          MaterialPageRoute(builder: (_) => const StartPage()),
    );
  }
}

/// Shows onboarding first, then the main app.
class StartPage extends StatelessWidget {
  const StartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) =>
          appState.onboardingDone ? const HomeShell() : const OnboardingScreen(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          MatchesScreen(),
          NewsScreen(),
          LeaguesScreen(),
          FollowingScreen(),
          MoreScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() { _index = i; }),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.sports_soccer_outlined),
              selectedIcon: Icon(Icons.sports_soccer),
              label: 'Matches'),
          NavigationDestination(
              icon: Icon(Icons.newspaper_outlined),
              selectedIcon: Icon(Icons.newspaper),
              label: 'News'),
          NavigationDestination(
              icon: Icon(Icons.emoji_events_outlined),
              selectedIcon: Icon(Icons.emoji_events),
              label: 'Leagues'),
          NavigationDestination(
              icon: Icon(Icons.star_border),
              selectedIcon: Icon(Icons.star),
              label: 'Following'),
          NavigationDestination(
              icon: Icon(Icons.menu),
              selectedIcon: Icon(Icons.menu_open),
              label: 'More'),
        ],
      ),
    );
  }
}
