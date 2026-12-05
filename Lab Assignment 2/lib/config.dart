/// Supabase connection settings.
///
/// The defaults point at a local Supabase stack (`supabase start`), which is
/// what the submitted screenshots were taken against. Point the app at a
/// hosted project without editing the code:
///
///   flutter run \
///     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///     --dart-define=SUPABASE_ANON_KEY=eyJ...
///
/// On the Android emulator `localhost` is the emulator itself, so a local
/// stack is reached at 10.0.2.2.
class Config {
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'http://10.0.2.2:54431',
  );

  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZS1kZW1vIiwicm9sZSI6ImFub24iLCJleHAiOjE5ODM4MTI5OTZ9.CRXP1A7WOeoJeXxjNni43kdQwgnWNReilDMblYTn_I0',
  );

  /// Supabase rejects anything shorter; the form checks the same number so
  /// the user is told before the request is made.
  static const minPasswordLength = 6;
}
