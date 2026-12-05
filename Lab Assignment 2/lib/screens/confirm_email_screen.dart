import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';

/// Shown after registering while Supabase waits for the emailed link to be
/// opened. The account exists at this point but has no session yet.
class ConfirmEmailScreen extends StatefulWidget {
  final String email;

  const ConfirmEmailScreen({super.key, required this.email});

  @override
  State<ConfirmEmailScreen> createState() => _ConfirmEmailScreenState();
}

class _ConfirmEmailScreenState extends State<ConfirmEmailScreen> {
  bool busy = false;
  String? error;
  String? success;

  Future<void> _resend() async {
    setState(() {
      busy = true;
      error = null;
      success = null;
    });
    try {
      await AuthService.instance.resendConfirmation(widget.email);
      if (!mounted) return;
      setState(() => success = 'Confirmation email sent again.');
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() => error = failure.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuthBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  const Icon(Icons.mark_email_unread_rounded,
                      size: 66, color: Colors.white),
                  const SizedBox(height: 14),
                  const Text(
                    'Confirm your email',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),
                  AuthCard(
                    child: Column(
                      children: [
                        const Text(
                          'Your account has been created. We sent a '
                          'confirmation link to:',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 11),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            widget.email,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF4338CA),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Open that link, then come back and sign in.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                        const SizedBox(height: 18),
                        AuthMessage(error: error, success: success),
                        AuthButton(
                          label: 'Back to Login',
                          icon: Icons.login_rounded,
                          busy: false,
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: busy ? null : _resend,
                          icon: busy
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2),
                                )
                              : const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Resend confirmation email'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
