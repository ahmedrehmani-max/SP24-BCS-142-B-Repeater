# Lab Assignment 2 — Registration & Login using Supabase Authentication

**CSC303 – Mobile Application Development · Lab Assignment No. 2 (CLO-3)**

A Flutter app with email-based registration and login built on **Supabase
Authentication**. Users create an account, confirm their email, sign in, and
land on a Home screen showing the details Supabase holds for them.

## Screens

| Screen | What it does |
|---|---|
| **Login** | Email + password, with a link to registration |
| **Registration** | Email, password and confirm password |
| **Confirm email** | Shown after registering while Supabase waits for the emailed link; can resend it |
| **Home** | The signed-in user's details, fetched from Supabase |

## Authentication flow

1. **Register** — `auth.signUp(email, password)` creates the user. With email
   confirmation enabled the response has a user but **no session**, which is
   how the app knows to show the Confirm-email screen rather than Home.
2. **Confirm** — the user opens the link in the email. Until they do, signing
   in is refused with *"Please confirm your email address before signing in."*
3. **Login** — `auth.signInWithPassword(email, password)` returns a session.
4. **Fetch user** — Home calls `auth.getUser()` to read the account from the
   server rather than trusting the cached copy, and shows email, user ID,
   confirmation time, created / last-sign-in times, provider and session
   expiry.
5. **Logout** — `auth.signOut()`.

Routing is handled by an `AuthGate` listening to `onAuthStateChange`, so
signing in or out moves the app by itself, and a stored session reopens
straight on Home.

## Validation

Checked in the form before any request is sent:

| Field | Rules |
|---|---|
| Email | required; must match an email pattern; whitespace trimmed |
| Password | required; at least 6 characters (Supabase's minimum) |
| Confirm password | required; must match the password |

Errors appear under each field as you type, and the request result is shown in
a coloured strip above the button. Supabase's raw errors are translated into
readable messages — wrong password, unconfirmed email, email already
registered, rate limited, or server unreachable.

## Project structure

```
lib/
  main.dart                          entry point + AuthGate routing
  config.dart                        Supabase URL and key
  services/auth_service.dart         signUp / signIn / signOut / getUser
  screens/login_screen.dart          Login
  screens/register_screen.dart       Registration
  screens/confirm_email_screen.dart  Email confirmation
  screens/home_screen.dart           Logged-in user data
  widgets/auth_widgets.dart          shared fields, buttons, validators
test/widget_test.dart                14 validation and widget tests
```

## Configuration

`lib/config.dart` holds the connection settings. Override without editing
code:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your_anon_key
```

The committed default points at a local Supabase stack (`supabase start`),
which is what the screenshots were taken against. On the Android emulator a
local stack is `10.0.2.2`, not `localhost`.

Email confirmation must be enabled on the project for the Confirm-email
screen to appear (`[auth.email] enable_confirmations = true` locally, or
Authentication → Providers → Email in a hosted project). With it off, sign-up
returns a session immediately and the app goes straight to Home.

## Running it

```bash
flutter pub get
flutter run
flutter test
```

## Screenshots

### Login

| Login screen | Validation errors |
|---|---|
| ![Login](screenshots/01_login.png) | ![Login validation](screenshots/02_login_validation.png) |

### Registration

| Password mismatch caught | Filled in |
|---|---|
| ![Register validation](screenshots/03_register_validation.png) | ![Register](screenshots/04_register_filled.png) |

### Email confirmation

| In-app confirmation screen | Sign-in refused until confirmed |
|---|---|
| ![Confirm email](screenshots/05_confirm_email.png) | ![Unconfirmed](screenshots/06_login_unconfirmed_error.png) |

The confirmation email that Supabase sent:

![Confirmation email](screenshots/09_confirmation_email.png)

### Home screen

User details fetched from Supabase after signing in:

![Home](screenshots/07_home.png)

### Supabase Auth table

The registered user in Supabase Authentication — the UID matches the one shown
on the Home screen:

![Supabase auth users](screenshots/08_supabase_auth_users.png)
