import 'package:flutter_test/flutter_test.dart';
import 'package:sarzmate/features/auth/validators.dart';

void main() {
  test('email', () {
    expect(validateEmail(''), isNotNull);
    expect(validateEmail('diya'), isNotNull);
    expect(validateEmail('diya@gmail'), isNotNull);
    expect(validateEmail('diya@gmail.com'), isNull);
  });

  test('password', () {
    expect(validatePassword(''), isNotNull);
    expect(validatePassword('12345'), isNotNull);
    expect(validatePassword('123456'), isNull);
  });
  test('name', () {
    expect(validateName(''), isNotNull);
    expect(validateName('D'), isNotNull);
    expect(validateName('Diya'), isNull);
  });

  test('confirm password', () {
    expect(validateConfirm('123456', ''), isNotNull);
    expect(validateConfirm('123456', '654321'), isNotNull);
    expect(validateConfirm('123456', '123456'), isNull);
  });
}