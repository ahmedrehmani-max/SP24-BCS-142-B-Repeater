import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';
import 'register_screen.dart';

/// Sign in with an email and password.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();

  bool busy = false;
  String? error;
  String? success;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      error = null;
      success = null;
    });
    if (!formKey.currentState!.validate()) return;

    setState(() => busy = true);
    try {
      await AuthService.instance.login(
        email: email.text,
        password: password.text,
      );
      // The auth gate notices the new session and swaps in the Home screen,
      // so there is nothing to navigate to here.
      if (!mounted) return;
      setState(() => success = 'Signed in successfully.');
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
                  const Icon(Icons.lock_person_rounded,
                      size: 62, color: Colors.white),
                  const SizedBox(height: 12),
                  const Text(
                    'Welcome Back',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const Text(
                    'Sign in to continue',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 22),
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
                            textInputAction: TextInputAction.done,
                            validator: Validators.password,
                            onSubmitted: (_) => _login(),
                          ),
                          AuthMessage(error: error, success: success),
                          AuthButton(
                            label: 'Login',
                            icon: Icons.login_rounded,
                            busy: busy,
                            onPressed: _login,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text("Don't have an account?"),
                              TextButton(
                                onPressed: busy
                                    ? null
                                    : () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const RegisterScreen(),
                                          ),
                                        ),
                                child: const Text('Register'),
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
