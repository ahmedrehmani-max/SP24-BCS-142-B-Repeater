/// Supabase connection settings.
///
/// These point at a local Supabase stack by default (`supabase start`), which
/// is what the submitted screenshots were taken against. Point them at a
/// hosted project without touching the code:
///
///   flutter run \
///     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///     --dart-define=SUPABASE_ANON_KEY=eyJ...
///
/// Note for Android: `localhost` inside the emulator is the emulator itself.
/// Use `http://10.0.2.2:54431` for a local stack, or the machine's LAN IP on
/// a physical device.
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

  static const studentsTable = 'students';

  /// How often a background sync runs while the device is online.
  static const syncInterval = Duration(seconds: 30);
}
