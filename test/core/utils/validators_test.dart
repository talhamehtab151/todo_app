import 'package:flutter_test/flutter_test.dart';
import 'package:todo_app/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('accepts valid emails', () {
      expect(Validators.email('jane@example.com'), isNull);
      expect(Validators.email(' jane.doe+todo@mail.co.uk '), isNull);
    });

    test('rejects empty and malformed emails', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('jane@'), isNotNull);
      expect(Validators.email('jane.example.com'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('requires 8+ characters with letters and numbers', () {
      expect(Validators.password('short1'), isNotNull);
      expect(Validators.password('onlyletters'), isNotNull);
      expect(Validators.password('12345678'), isNotNull);
      expect(Validators.password('secret123'), isNull);
    });
  });

  test('confirmPassword compares with the original', () {
    final validator = Validators.confirmPassword(() => 'secret123');
    expect(validator('secret123'), isNull);
    expect(validator('different1'), 'Passwords do not match');
  });

  test('todoTitle trims and limits length', () {
    expect(Validators.todoTitle('   '), isNotNull);
    expect(Validators.todoTitle('a' * 201), isNotNull);
    expect(Validators.todoTitle('Walk the dog'), isNull);
  });
}
