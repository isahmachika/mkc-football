import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth.dart';
import '../theme.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  Future<void> _signIn(BuildContext context) async {
    try {
      await auth.signInWithGoogle();
    } on AuthException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign in could not start. Try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('More', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: ListView(
        children: [
          StreamBuilder<AuthState>(
            stream: auth.changes,
            builder: (context, _) {
              final user = auth.currentUser;
              if (user == null) {
                return ListTile(
                  leading: const Icon(Icons.account_circle_outlined),
                  title: const Text('Sign in with Google',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Sign in to save your account',
                      style: TextStyle(color: MKCColors.muted)),
                  trailing: const Icon(Icons.chevron_right, color: MKCColors.muted),
                  onTap: () => _signIn(context),
                );
              }
              return ListTile(
                leading: const Icon(Icons.account_circle),
                title: Text(user.email ?? 'Signed in',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Tap to sign out',
                    style: TextStyle(color: MKCColors.muted)),
                trailing: const Icon(Icons.logout, color: MKCColors.muted),
                onTap: () => auth.signOut(),
              );
            },
          ),
          const _Tile(
              icon: Icons.workspace_premium_outlined,
              title: 'MKC Plus',
              subtitle: 'Coming later'),
          const _Tile(
              icon: Icons.checklist_outlined,
              title: 'Lineup Builder',
              subtitle: 'Coming later'),
          const _Tile(
              icon: Icons.swap_horiz,
              title: 'Transfer Center',
              subtitle: 'Market values need a licensed provider'),
          const _Tile(
              icon: Icons.notifications_outlined,
              title: 'Notifications',
              subtitle: 'Not connected yet'),
          const _Tile(
              icon: Icons.cloud_done_outlined,
              title: 'Live scores',
              subtitle: 'Connected through our secure server'),
          const _Tile(
              icon: Icons.info_outline,
              title: 'About',
              subtitle: 'MKC Football version 2.1'),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _Tile({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: const TextStyle(color: MKCColors.muted)),
      trailing: const Icon(Icons.chevron_right, color: MKCColors.muted),
    );
  }
}
