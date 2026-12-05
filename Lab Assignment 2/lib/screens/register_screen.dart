import 'package:flutter/material.dart';

import '../config.dart';
import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';
import 'confirm_email_screen.dart';

/// Create an account with email, password and a confirmation of the password.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();

  bool busy = false;
  String? error;
  String? success;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    setState(() {
      error = null;
      success = null;
    });
    if (!formKey.currentState!.validate()) return;

    setState(() => busy = true);
    try {
      final needsConfirmation = await AuthService.instance.register(
        email: email.text,
        password: password.text,
      );
      if (!mounted) return;

      if (needsConfirmation) {
        // Supabase made the account but is waiting on the emailed link.
        await Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ConfirmEmailScreen(email: email.text.trim()),
          ),
        );
        return;
      }

      // Confirmation disabled on the project: the session already exists and
      // the auth gate takes over.
      setState(() => success = 'Account created. Signing you in…');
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
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_rounded,
                          color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const Icon(Icons.person_add_alt_1_rounded,
                      size: 56, color: Colors.white),
                  const SizedBox(height: 10),
                  const Text(
                    'Create Account',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const Text(
                    'Register with your email address',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 18),
                  AuthCard(
                    child: Form(
                      key: formKey,
                      child: Column(
                        children: [
                          AuthField(
                            controller: email,
                            label: 'Email',
                            icon: Icons.mail_outline,
                            keyboardType: TextInputType.emailAddress,
                            validator: Validators.email,
                          ),
                          AuthField(
                            controller: password,
                            label: 'Password',
                            icon: Icons.lock_outline,
                            isPassword: true,
                            validator: Validators.password,
                          ),
                          AuthField(
                            controller: confirmPassword,
                            label: 'Confirm password',
                            icon: Icons.lock_reset_outlined,
                            isPassword: true,
                            textInputAction: TextInputAction.done,
                            validator:
                                Validators.confirmPassword(password),
                            onSubmitted: (_) => _register(),
                          ),
                          AuthMessage(error: error, success: success),
                          AuthButton(
                            label: 'Register',
                            icon: Icons.how_to_reg_rounded,
                            busy: busy,
                            onPressed: _register,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Password must be at least '
                            '${Config.minPasswordLength} characters.',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.grey,
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('Already registered?'),
                              TextButton(
                                onPressed:
                                    busy ? null : () => Navigator.pop(context),
                                child: const Text('Login'),
                              ),
                            ],
                          ),
                        ],
                      ),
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
