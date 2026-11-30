import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:todo_app/core/errors/failures.dart';
import 'package:todo_app/core/utils/result.dart';
import 'package:todo_app/features/profile/data/models/profile_model.dart';
import 'package:todo_app/features/profile/domain/entities/profile.dart';
import 'package:todo_app/features/profile/domain/repositories/profile_repository.dart';
import 'package:todo_app/features/profile/domain/usecases/update_profile_usecase.dart';

class MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  Profile profile(String name, {String email = 'jane@example.com'}) => Profile(
    id: '1',
    fullName: name,
    email: email,
    createdAt: DateTime(2026, 12, 1),
  );

  test('initials use first and last name, or the email', () {
    expect(profile('Jane Mary Doe').initials, 'JD');
    expect(profile('jane').initials, 'J');
    expect(profile('', email: 'zed@example.com').initials, 'Z');
  });

  test('ProfileModel.fromJson maps columns', () {
    final model = ProfileModel.fromJson({
      'id': '1',
      'full_name': 'Jane',
      'email': 'jane@example.com',
      'avatar_url': null,
      'created_at': '2026-12-01T00:00:00Z',
    });
    expect(model.fullName, 'Jane');
    expect(model.avatarUrl, isNull);
  });

  test('UpdateProfileUseCase rejects too-short names', () async {
    final repository = MockProfileRepository();
    final result = await UpdateProfileUseCase(repository)(' J ');

    expect((result as Err).failure, isA<ValidationFailure>());
    verifyNever(() => repository.updateFullName(any()));
  });

  test('UpdateProfileUseCase trims before saving', () async {
    final repository = MockProfileRepository();
    when(
      () => repository.updateFullName('Jane Doe'),
    ).thenAnswer((_) async => Ok(profile('Jane Doe')));

    await UpdateProfileUseCase(repository)('  Jane Doe  ');

    verify(() => repository.updateFullName('Jane Doe')).called(1);
  });
}
