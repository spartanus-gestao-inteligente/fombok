import 'package:fombok/fombok.dart';
import 'package:flutter_test/flutter_test.dart';

const _cpfDescriptor = FombokFieldDescriptor(
  className: 'Person',
  fieldName: 'cpf',
  type: FombokFieldType.cpf,
  optional: false,
  inputFormatter: FombokCpfRule.formatInput,
  parser: FombokCpfRule.parse,
  outputFormatter: FombokCpfRule.formatOutput,
  validator: FombokCpfRule.validate,
);

const _optionalEmailDescriptor = FombokFieldDescriptor(
  className: 'Person',
  fieldName: 'email',
  type: FombokFieldType.email,
  optional: true,
  inputFormatter: FombokEmailRule.formatInput,
  parser: FombokEmailRule.parse,
  outputFormatter: FombokEmailRule.formatOutput,
  validator: FombokEmailRule.validate,
  constraints: [FombokConstraint.email()],
);

const _constrainedDescriptor = FombokFieldDescriptor(
  className: 'Person',
  fieldName: 'name',
  type: FombokFieldType.text,
  optional: false,
  inputFormatter: FombokTextRule.formatInput,
  parser: FombokTextRule.parse,
  outputFormatter: FombokTextRule.formatOutput,
  validator: FombokTextRule.validate,
  constraints: [
    FombokConstraint.notNull(),
    FombokConstraint.size(min: 2, max: 10),
    FombokConstraint.pattern(r'^[A-Z][a-z]+$'),
  ],
);

void main() {
  group('FombokFieldDescriptor', () {
    test('formats input, parses and formats output through the type rule', () {
      expect(_cpfDescriptor.formatInput('52998224725'), '529.982.247-25');
      expect(_cpfDescriptor.parse('529.982.247-25'), '52998224725');
      expect(_cpfDescriptor.format('52998224725'), '529.982.247-25');
    });

    test('reports required for a missing value on a mandatory field', () {
      expect(_cpfDescriptor.validate(null), ['required']);
      expect(_cpfDescriptor.validate(''), ['required']);
      expect(_cpfDescriptor.isValid('529.982.247-25'), isTrue);
    });

    test('accepts a missing value on an optional field', () {
      expect(_optionalEmailDescriptor.validate(null), isEmpty);
      expect(_optionalEmailDescriptor.validate(''), isEmpty);
      expect(_optionalEmailDescriptor.validate('ada@example.com'), isEmpty);
      expect(_optionalEmailDescriptor.validate('ada@'), [
        'email',
        'email.invalid',
      ]);
    });

    test('runs the Bean Validation constraints', () {
      expect(_constrainedDescriptor.validate('Ada'), isEmpty);
      expect(_constrainedDescriptor.validate(null), ['notNull']);
      expect(_constrainedDescriptor.validate('A'), ['size', 'pattern']);
      expect(_constrainedDescriptor.validate('Abcdefghijk'), ['size']);
      expect(_constrainedDescriptor.validate('ada'), ['pattern']);
    });

    test('reports the type violation alongside the constraints', () {
      expect(_optionalEmailDescriptor.validate('a..b@example.com'), [
        'email',
        'email.invalid',
      ]);
    });

    test('key is ClassName.fieldName', () {
      expect(_cpfDescriptor.key, 'Person.cpf');
    });
  });

  group('FombokConstraint', () {
    test('size bounds both ends', () {
      const constraint = FombokConstraint.size(min: 1, max: 3);
      expect(constraint.check('ab'), isEmpty);
      expect(constraint.check(''), ['size']);
      expect(constraint.check('abcd'), ['size']);
    });

    test('size counts a list by its elements', () {
      const constraint = FombokConstraint.size(min: 2);
      expect(constraint.check([1, 2]), isEmpty);
      expect(constraint.check([1]), ['size']);
    });

    test('notNull rejects null and blank text', () {
      const constraint = FombokConstraint.notNull();
      expect(constraint.check(null), ['notNull']);
      expect(constraint.check('  '), ['notNull']);
      expect(constraint.check('x'), isEmpty);
    });

    test('pattern uses a regular expression', () {
      const constraint = FombokConstraint.pattern(r'^\d{3}$');
      expect(constraint.check('123'), isEmpty);
      expect(constraint.check('12a'), ['pattern']);
    });

    test('an invalid pattern reports a violation instead of throwing', () {
      const constraint = FombokConstraint.pattern('([a-z');
      expect(constraint.check('abc'), ['pattern']);
    });

    test('an overlong text is rejected without running the expression', () {
      const constraint = FombokConstraint.pattern(r'^[a-z]+$');
      expect(constraint.check('a' * 257), ['pattern']);
      expect(constraint.check('a' * 256), isEmpty);
    });

    test('a nested quantifier pattern is rejected without running it', () {
      const constraint = FombokConstraint.pattern(r'^(a+)+$');
      expect(constraint.check('aaaa'), ['pattern']);
    });
  });
}
