import 'package:equatable/equatable.dart';

class Profile extends Equatable {
  const Profile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.createdAt,
    this.avatarUrl,
  });

  final String id;
  final String fullName;
  final String email;
  final String? avatarUrl;
  final DateTime createdAt;

  /// "Jane Doe" → "JD", used for the avatar placeholder.
  String get initials {
    final source = fullName.trim().isNotEmpty ? fullName : email;
    final parts = source
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  String get displayName => fullName.trim().isNotEmpty ? fullName : email;

  @override
  List<Object?> get props => [id, fullName, email, avatarUrl, createdAt];
}
