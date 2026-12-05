// Tests for the input validation rules used by the Login and Registration
// forms.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:supabase_registration/config.dart';
import 'package:supabase_registration/widgets/auth_widgets.dart';

void main() {
  group('email validation', () {
    test('an empty email is rejected', () {
      expect(Validators.email(''), 'Email is required');
      expect(Validators.email('   '), 'Email is required');
      expect(Validators.email(null), 'Email is required');
    });

    test('a malformed email is rejected', () {
      for (final bad in [
        'not-an-email',
        'missing@domain',
        '@nouser.com',
        'spaces in@mail.com',
        'trailing@dot.',
      ]) {
        expect(Validators.email(bad), isNotNull, reason: bad);
      }
    });

    test('a valid email passes', () {
      for (final good in [
        'student@example.com',
        'ahmad.sattar+tag@mail.co.uk',
        'a_b-c@sub.domain.org',
      ]) {
        expect(Validators.email(good), isNull, reason: good);
      }
    });

    test('surrounding whitespace is ignored', () {
      expect(Validators.email('  student@example.com  '), isNull);
    });
  });

  group('password validation', () {
    test('an empty password is rejected', () {
      expect(Validators.password(''), 'Password is required');
      expect(Validators.password(null), 'Password is required');
    });

    test('a short password is rejected with the minimum length', () {
      final short = 'a' * (Config.minPasswordLength - 1);
      expect(
        Validators.password(short),
        contains('${Config.minPasswordLength}'),
      );
    });

    test('a password at the minimum length passes', () {
      expect(Validators.password('a' * Config.minPasswordLength), isNull);
    });
  });

  group('confirm password validation', () {
    late TextEditingController password;

    setUp(() => password = TextEditingController(text: 'secret123'));
    tearDown(() => password.dispose());

    test('an empty confirmation is rejected', () {
      expect(
        Validators.confirmPassword(password)(''),
        'Please confirm your password',
      );
    });

    test('a mismatch is reported', () {
      expect(
        Validators.confirmPassword(password)('different'),
        'Passwords do not match',
      );
    });

    test('a match passes', () {
      expect(Validators.confirmPassword(password)('secret123'), isNull);
    });
  });

  group('message strip', () {
    testWidgets('shows nothing when there is no message', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: AuthMessage())),
      );
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('shows an error with its icon', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AuthMessage(error: 'Incorrect password')),
        ),
      );
      expect(find.text('Incorrect password'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('shows a success message with its icon', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AuthMessage(success: 'Signed in')),
        ),
      );
      expect(find.text('Signed in'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    });
  });

  group('password field', () {
    testWidgets('starts hidden and can be revealed', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AuthField(
              controller: controller,
              label: 'Password',
              icon: Icons.lock_outline,
              isPassword: true,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    });
  });
}
