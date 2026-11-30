import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile_model.dart';

abstract interface class ProfileRemoteDataSource {
  Future<ProfileModel> fetchProfile();

  Future<ProfileModel> updateFullName(String fullName);
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  const ProfileRemoteDataSourceImpl(this._client);

  final SupabaseClient _client;

  static const String _table = 'profiles';
  static const String _columns = 'id, full_name, email, avatar_url, created_at';

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const AuthException('Not signed in', code: 'session_not_found');
    }
    return id;
  }

  @override
  Future<ProfileModel> fetchProfile() async {
    // RLS already limits this to the caller's row; filtering by id as well
    // makes the intent explicit and uses the primary key index.
    final row = await _client
        .from(_table)
        .select(_columns)
        .eq('id', _userId)
        .maybeSingle();
    if (row != null) return ProfileModel.fromJson(row);

    // Normally the handle_new_user trigger creates the profile at sign-up.
    // Accounts created before that migration existed have none, so create it
    // now (allowed by the "insert their own profile" RLS policy).
    final user = _client.auth.currentUser!;
    final name = user.userMetadata?['full_name'];
    final created = await _client
        .from(_table)
        .insert({
          'id': user.id,
          'email': user.email ?? '',
          'full_name': name is String ? name : '',
        })
        .select(_columns)
        .single();
    return ProfileModel.fromJson(created);
  }

  @override
  Future<ProfileModel> updateFullName(String fullName) async {
    final row = await _client
        .from(_table)
        .update({'full_name': fullName})
        .eq('id', _userId)
        .select(_columns)
        .single();
    return ProfileModel.fromJson(row);
  }
}
