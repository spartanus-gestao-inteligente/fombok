import 'package:fombok/src/builder/enum_code_generator.dart';
import 'package:fombok/src/builder/field_descriptor_generator.dart';
import 'package:fombok/src/builder/generated_identifier_prefix.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('fombokEnumWireName', () {
    test('single word is uppercased as is', () {
      expect(fombokEnumWireName('active'), 'ACTIVE');
    });

    test('multi word camel case becomes upper snake', () {
      expect(fombokEnumWireName('pendingPayment'), 'PENDING_PAYMENT');
      expect(
        fombokEnumWireName('awaitingDocumentReview'),
        'AWAITING_DOCUMENT_REVIEW',
      );
    });

    test('acronym followed by a word splits at the boundary', () {
      expect(fombokEnumWireName('paymentPending'), 'PAYMENT_PENDING');
    });
  });

  group('fombokIdentifierPrefixFor', () {
    test('builds an upper camel prefix from the source path', () {
      expect(
        fombokIdentifierPrefixFor('lib/features/user/model.dart'),
        'FeaturesUserModel',
      );
      expect(
        fombokIdentifierPrefixFor('lib/example/order_model.dart'),
        'ExampleOrderModel',
      );
      expect(
        fombokLowerIdentifierPrefixFor('lib/example/order_model.dart'),
        'exampleOrderModel',
      );
    });
  });

  group('fombokFieldTypeMismatch', () {
    test('an int with the CPF binding is a readable generation error', () {
      final message = fombokFieldTypeMismatch(
        annotation: 'Cpf',
        fieldType: 'int',
        sourcePath: 'lib/example/person.dart',
        className: 'Person',
        fieldName: 'cpf',
      );
      expect(message, isNotNull);
      expect(message, contains('lib/example/person.dart'));
      expect(message, contains('Person.cpf'));
      expect(message, contains('@Cpf'));
      expect(message, contains('String'));
      expect(message, contains('int'));
    });

    test('compatible types pass, nullable or not', () {
      expect(
        fombokFieldTypeMismatch(
          annotation: 'Cpf',
          fieldType: 'String',
          sourcePath: 'lib/person.dart',
          className: 'Person',
          fieldName: 'cpf',
        ),
        isNull,
      );
      expect(
        fombokFieldTypeMismatch(
          annotation: 'Cpf',
          fieldType: 'String?',
          sourcePath: 'lib/person.dart',
          className: 'Person',
          fieldName: 'cpf',
        ),
        isNull,
      );
    });

    test('money binds to FombokMoney and rejects String', () {
      expect(
        fombokFieldTypeMismatch(
          annotation: 'Money',
          fieldType: 'String',
          sourcePath: 'lib/order.dart',
          className: 'Order',
          fieldName: 'total',
        ),
        isNotNull,
      );
      expect(
        fombokFieldTypeMismatch(
          annotation: 'Money',
          fieldType: 'FombokMoney?',
          sourcePath: 'lib/order.dart',
          className: 'Order',
          fieldName: 'total',
        ),
        isNull,
      );
    });

    test('date accepts the local date types and String', () {
      for (final type in ['FombokLocalDate', 'FombokLocalDateTime', 'String']) {
        expect(
          fombokFieldTypeMismatch(
            annotation: 'Date',
            fieldType: type,
            sourcePath: 'lib/order.dart',
            className: 'Order',
            fieldName: 'createdAt',
          ),
          isNull,
        );
      }
      expect(
        fombokFieldTypeMismatch(
          annotation: 'Date',
          fieldType: 'DateTime',
          sourcePath: 'lib/order.dart',
          className: 'Order',
          fieldName: 'createdAt',
        ),
        isNotNull,
      );
    });

    test('Size accepts text and collections, not int', () {
      expect(
        fombokFieldTypeMismatch(
          annotation: 'Size',
          fieldType: 'List<String>',
          sourcePath: 'lib/order.dart',
          className: 'Order',
          fieldName: 'items',
        ),
        isNull,
      );
      expect(
        fombokFieldTypeMismatch(
          annotation: 'Size',
          fieldType: 'int',
          sourcePath: 'lib/order.dart',
          className: 'Order',
          fieldName: 'count',
        ),
        isNotNull,
      );
    });

    test('NotNull accepts any type', () {
      expect(
        fombokFieldTypeMismatch(
          annotation: 'NotNull',
          fieldType: 'int',
          sourcePath: 'lib/order.dart',
          className: 'Order',
          fieldName: 'count',
        ),
        isNull,
      );
    });
  });
}
