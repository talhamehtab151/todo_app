/// Compile-time configuration passed in with
/// `--dart-define-from-file=config/dev.json`.
///
/// Values are baked into the build, so only put **public** values here.
/// The Supabase publishable key is safe to ship because Row Level Security
/// decides what each user can access. Never put the secret / service_role key
/// in a Flutter app.
abstract final class Env {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Fails fast with a readable message instead of a confusing network error
  /// later on.
  static void validate() {
    final missing = <String>[
      if (supabaseUrl.isEmpty) 'SUPABASE_URL',
      if (supabasePublishableKey.isEmpty) 'SUPABASE_PUBLISHABLE_KEY',
    ];

    if (missing.isNotEmpty) {
      throw StateError(
        'Missing configuration: ${missing.join(', ')}.\n'
        'Copy config/dev.example.json to config/dev.json, fill in your '
        'Supabase values, and run with '
        '--dart-define-from-file=config/dev.json',
      );
    }

    if (supabasePublishableKey.startsWith('sb_secret_')) {
      throw StateError(
        'SUPABASE_PUBLISHABLE_KEY contains a secret key. Use the '
        'publishable key (sb_publishable_...) instead. Secret keys must '
        'never be shipped inside an app.',
      );
    }
  }
}
