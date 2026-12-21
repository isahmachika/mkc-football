import 'package:supabase_flutter/supabase_flutter.dart';

/// Must match the URL added in Supabase (Authentication → URL Configuration → Redirect URLs)
/// and the intent filter in android/app/src/main/AndroidManifest.xml.
const String authRedirect = 'io.supabase.mkcfootball://login-callback/';

/// Google sign-in through Supabase. The browser opens, then the app receives the session.
class AuthService {
  SupabaseClient get _client => Supabase.instance.client;

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get changes => _client.auth.onAuthStateChange;

  Future<void> signInWithGoogle() async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: authRedirect,
    );
  }

  Future<void> signOut() => _client.auth.signOut();
}

final AuthService auth = AuthService();
