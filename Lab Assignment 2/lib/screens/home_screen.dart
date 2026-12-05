import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';

/// Shown once a session exists. Everything here is read from the
/// authenticated user Supabase returned.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  User? user = AuthService.instance.currentUser;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  /// Re-reads the account from the server rather than trusting the cached
  /// copy in the session.
  Future<void> _refresh() async {
    final fresh = await AuthService.instance.refreshUser();
    if (!mounted) return;
    setState(() => user = fresh);
  }

  Future<void> _logout() async {
    setState(() => busy = true);
    try {
      await AuthService.instance.logout();
      // The auth gate swaps back to the Login screen on its own.
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() => busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failure.message),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = user;
    final session = AuthService.instance.currentSession;

    return Scaffold(
      body: AuthBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(22),
              children: [
                const SizedBox(height: 10),
                const Icon(Icons.verified_user_rounded,
                    size: 60, color: Colors.white),
                const SizedBox(height: 10),
                const Text(
                  'You are signed in',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  account?.email ?? '—',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 22),
                AuthCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Account details',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Fetched from Supabase Authentication.',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 14),
                      _row(Icons.mail_outline, 'Email', account?.email ?? '—'),
                      _row(Icons.fingerprint_rounded, 'User ID',
                          account?.id ?? '—'),
                      _row(
                        Icons.mark_email_read_outlined,
                        'Email confirmed',
                        account?.emailConfirmedAt == null
                            ? 'Not confirmed'
                            : _formatted(account!.emailConfirmedAt!),
                      ),
                      _row(Icons.event_available_outlined, 'Account created',
                          _formatted(account?.createdAt)),
                      _row(Icons.login_rounded, 'Last sign in',
                          _formatted(account?.lastSignInAt)),
                      _row(Icons.badge_outlined, 'Provider',
                          account?.appMetadata['provider']?.toString() ?? '—'),
                      _row(Icons.vpn_key_outlined, 'Session expires',
                          session?.expiresAt == null
                              ? '—'
                              : _formatted(
                                  DateTime.fromMillisecondsSinceEpoch(
                                    session!.expiresAt! * 1000,
                                  ).toIso8601String(),
                                )),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                AuthButton(
                  label: 'Log out',
                  icon: Icons.logout_rounded,
                  busy: busy,
                  onPressed: _logout,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: const Color(0xFF4F46E5)),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                  ),
                  SelectableText(
                    value,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  static String _formatted(String? iso) {
    if (iso == null) return '—';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final local = parsed.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year}  '
        '${two(local.hour)}:${two(local.minute)}';
  }
}
