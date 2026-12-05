import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';

/// Raised for anything the user should read as a message rather than a crash.
class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);

  @override
  String toString() => message;
}

/// Everything the app does with Supabase Authentication.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static Future<void> init() async {
    await Supabase.initialize(
      url: Config.supabaseUrl,
      publishableKey: Config.supabaseAnonKey,
    );
  }

  GoTrueClient get _auth => Supabase.instance.client.auth;

  User? get currentUser => _auth.currentUser;
  Session? get currentSession => _auth.currentSession;
  bool get isSignedIn => currentSession != null;

  /// Emits on sign-in, sign-out and token refresh, so the UI can follow.
  Stream<AuthState> get onAuthStateChange => _auth.onAuthStateChange;

  /// Registers a new account.
  ///
  /// Returns true when Supabase has created the user but is waiting for the
  /// email to be confirmed — the caller then shows the "check your inbox"
  /// screen instead of going to Home.
  Future<bool> register({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _auth.signUp(
        email: email.trim(),
        password: password,
      );

      if (response.user == null) {
        throw const AuthFailure('Registration failed. Please try again.');
      }

      // With email confirmation switched on, Supabase returns a user but no
      // session until the link in the email is opened.
      return response.session == null;
    } on AuthException catch (error) {
      throw AuthFailure(_readable(error));
    } catch (error) {
      throw AuthFailure(_network(error));
    }
  }

  /// Signs an existing user in.
  Future<void> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      if (response.session == null) {
        throw const AuthFailure('Could not sign in. Please try again.');
      }
    } on AuthException catch (error) {
      throw AuthFailure(_readable(error));
    } catch (error) {
      throw AuthFailure(_network(error));
    }
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
    } on AuthException catch (error) {
      throw AuthFailure(_readable(error));
    }
  }

  /// Sends the confirmation email again.
  Future<void> resendConfirmation(String email) async {
    try {
      await _auth.resend(type: OtpType.signup, email: email.trim());
    } on AuthException catch (error) {
      throw AuthFailure(_readable(error));
    } catch (error) {
      throw AuthFailure(_network(error));
    }
  }

  /// Re-reads the signed-in user from the server.
  Future<User?> refreshUser() async {
    try {
      final response = await _auth.getUser();
      return response.user;
    } catch (_) {
      return currentUser;
    }
  }

  /// Turns Supabase's wording into something a user can act on.
  static String _readable(AuthException error) {
    final message = error.message.toLowerCase();

    if (message.contains('invalid login credentials')) {
      return 'Incorrect email or password.';
    }
    if (message.contains('email not confirmed')) {
      return 'Please confirm your email address before signing in.';
    }
    if (message.contains('already registered') ||
        message.contains('already been registered')) {
      return 'An account with this email already exists. Try signing in.';
    }
    if (message.contains('password should be at least')) {
      return 'Password must be at least '
          '${Config.minPasswordLength} characters.';
    }
    if (message.contains('unable to validate email') ||
        message.contains('invalid email')) {
      return 'That email address is not valid.';
    }
    if (message.contains('rate limit') || message.contains('too many')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    return error.message;
  }

  static String _network(Object error) =>
      'Could not reach the server. Check your connection and try again.\n'
      '($error)';
}
