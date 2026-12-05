// CSC303 - Mobile Application Development
// Lab Assignment No. 2 (CLO-3)
// Registration & Login System using Supabase Authentication (email based)

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthService.init();
  runApp(const RegistrationApp());
}

class RegistrationApp extends StatelessWidget {
  const RegistrationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Supabase Registration',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4F46E5)),
      ),
      home: const AuthGate(),
    );
  }
}

/// Decides which screen to show based on the Supabase session.
///
/// Listening to the auth stream means signing in or out moves the app on its
/// own — no screen has to navigate after a successful request, and a session
/// restored from storage opens straight on Home.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: AuthService.instance.onAuthStateChange,
      builder: (context, snapshot) {
        final session =
            snapshot.data?.session ?? AuthService.instance.currentSession;
        return session == null ? const LoginScreen() : const HomeScreen();
      },
    );
  }
}
