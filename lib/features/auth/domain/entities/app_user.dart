import 'package:equatable/equatable.dart';

/// The signed-in user, as the rest of the app sees it.
/// Intentionally small: profile details live in the profile feature.
class AppUser extends Equatable {
  const AppUser({required this.id, required this.email, this.fullName});

  final String id;
  final String email;
  final String? fullName;

  @override
  List<Object?> get props => [id, email, fullName];
}
