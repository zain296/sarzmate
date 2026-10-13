import 'package:flutter_test/flutter_test.dart';
import 'package:sarzmate/app/responsive/size_class.dart';

void main() {
  test('phones are compact', () {
    expect(sizeClassFor(360), SizeClass.compact);
    expect(sizeClassFor(599), SizeClass.compact);
  });

  test('600 to 839 is medium', () {
    expect(sizeClassFor(600), SizeClass.medium);
    expect(sizeClassFor(839), SizeClass.medium);
  });

  test('840 and up is expanded', () {
    expect(sizeClassFor(840), SizeClass.expanded);
    expect(sizeClassFor(1280), SizeClass.expanded);
  });
}