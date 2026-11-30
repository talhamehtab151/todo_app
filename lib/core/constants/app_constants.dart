import 'package:flutter/foundation.dart';

abstract final class AppConstants {
  static const String appName = 'Todo App';

  /// Deep link that Supabase emails (confirm sign-up, reset password) send the
  /// user back to. On mobile it opens the app, and supabase_flutter picks up
  /// the session from it automatically.
  ///
  /// It must also be added in Supabase Dashboard → Authentication →
  /// URL Configuration → Redirect URLs. Schemes cannot contain "_", which is
  /// why this uses "todoapp" instead of the package name.
  static const String mobileAuthRedirectUrl =
      'com.importantodo.todoapp://auth-callback';

  /// On web, Supabase redirects back to the page that started the flow.
  static String? get authRedirectUrl =>
      kIsWeb ? Uri.base.origin : mobileAuthRedirectUrl;
}
