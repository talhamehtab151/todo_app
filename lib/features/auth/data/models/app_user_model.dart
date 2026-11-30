import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/app_user.dart';

/// Converts Supabase's `User` object into our domain [AppUser].
class AppUserModel extends AppUser {
  const AppUserModel({required super.id, required super.email, super.fullName});

  factory AppUserModel.fromSupabaseUser(User user) {
    final name = user.userMetadata?['full_name'];
    return AppUserModel(
      id: user.id,
      email: user.email ?? '',
      fullName: name is String && name.isNotEmpty ? name : null,
    );
  }
}
