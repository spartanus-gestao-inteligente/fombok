/// Generation behaviour of the data layer: field descriptors and enum codecs.
///
/// Two contracts are only observable while the generator runs, so they are
/// tested here against the real `build_runner`, in an isolated copy of this
/// package:
///
/// - decision 0035: a type incompatible with the binding annotation stops the
///   generation with a readable English message naming the file, the class, the
///   field, the annotation and the expected type. A wrong type must fail the
///   generation, never emit a descriptor that lies about the field.
/// - decision 0041: the `override` map of fombok.yaml replaces the default
///   transform of an enum member, and an override that names a member which does
///   not exist, an empty wire value, two members landing on the same wire value
///   and an enum without `fombokUnknown` are generation errors.
///
/// Decision 0044 forbids a silent failure, so every one of these stops is also
/// checked to carry a message a developer can act on.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../support/isolated_fombok_project.dart';

/// Generation is a real build, so the group carries a generous timeout.
const Timeout generationTestTimeout = Timeout(Duration(minutes: 8));

/// A model whose annotated fields are all typed as the annotations expect.
const String validAnnotatedModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class Customer {
  Customer({required this.cpf, this.total, this.birthday, this.email});

  @Cpf(optional: true)
  @NotNull()
  final String cpf;

  @Money(currency: 'BRL', scale: 2)
  final FombokMoney? total;

  @Date()
  final FombokLocalDate? birthday;

  @Email(optional: true)
  @Size(min: 5, max: 120)
  final String? email;
}
''';

/// The same shape of model with the CPF binding on a field of the wrong type.
const String cpfOnIntegerModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class BrokenCustomer {
  BrokenCustomer({required this.cpf});

  @Cpf()
  final int cpf;
}
''';

const String moneyOnTextModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class BrokenOrder {
  BrokenOrder({required this.total});

  @Money()
  final String total;
}
''';

const String sizeOnIntegerModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class BrokenBox {
  BrokenBox({required this.count});

  @Size(min: 1, max: 10)
  final int count;
}
''';

const String twoBindingsOnOneFieldModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class BrokenPerson {
  BrokenPerson({required this.document});

  @Cpf()
  @Cnpj()
  final String document;
}
''';

const String invalidPatternModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class BrokenPattern {
  BrokenPattern({required this.code});

  @Pattern('([a-z')
  final String code;
}
''';

const String emptyPatternModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class EmptyPattern {
  EmptyPattern({required this.code});

  @Pattern('')
  final String code;
}
''';

const String noModelAnnotationModel = '''
import 'package:fombok/fombok.dart';

class LooseModel {
  LooseModel({required this.name});

  @NotNull()
  final String name;
}
''';

const String enumModelSource = '''
enum OrderState { pendingPayment, active, awaitingReview, fombokUnknown }
''';

const String openEnumModelSource = '''
import 'package:fombok/fombok.dart';

@FombokEnum()
enum OrderState { pendingPayment, active, awaitingReview }
''';

const String messageBackModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class MessageBackModel {
  MessageBackModel({this.email, this.cpf, this.name, this.phone});

  @Email(messageBack: true)
  final String? email;

  @Cpf(optional: true, message: 'CPF local')
  @MessageBack()
  final String? cpf;

  @NotNull(messageBack: true)
  final String? name;

  @MessageBack()
  final String? phone;
}
''';

const String overrideTargetModel = '''
class OverrideTarget {
  OverrideTarget({required this.name});
  final String name;
}
''';

const String moneyCurrencyInjectionModel = r'''
import 'package:fombok/fombok.dart';

@FombokModel()
class MoneyInjection {
  MoneyInjection({this.total});
  @Money(currency: r'$X')
  final FombokMoney? total;
}
''';

const String nestedPatternModel = r'''
import 'package:fombok/fombok.dart';

@FombokModel()
class NestedPattern {
  NestedPattern({required this.value});
  @Pattern(r'^(\w+)+$')
  final String value;
}
''';

const String dynamicRuleModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class DynamicRuleModel {
  DynamicRuleModel({
    required this.locale,
    required this.currency,
    required this.phone,
    required this.birthDate,
  });

  final String locale;
  final String currency;

  @Phone(localeField: 'locale')
  final String phone;

  @Date(localeField: 'locale')
  final FombokLocalDate birthDate;

  @Money(currencyField: 'currency')
  final FombokMoney? income;
}
''';

const String phoneOptionsModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class PhoneOptionsModel {
  PhoneOptionsModel({this.mobile, this.landline});

  @Phone(ddi: true, type: FombokPhoneType.mobile)
  final String? mobile;

  @Phone(locale: 'pt-BR', ddd: false, type: FombokPhoneType.landline)
  final String? landline;
}
''';

const String ambiguousPatternModel = r'''
import 'package:fombok/fombok.dart';

@FombokModel()
class AmbiguousPattern {
  AmbiguousPattern({required this.value});
  @Pattern(r'^(a|aa)+$')
  final String value;
}
''';

const String controlMessageModel = r'''
import 'package:fombok/fombok.dart';

@FombokModel()
class ControlMessageModel {
  ControlMessageModel({this.name});
  @NotNull(message: 'line1\rline2\x01')
  final String? name;
}
''';

const String brokenLocaleFieldModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class BrokenLocaleField {
  BrokenLocaleField({required this.phone});

  @Phone(localeField: 'missingLocale')
  final String phone;
}
''';

const String conflictingEmailMessageBackModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class BadEmailMessageBack {
  BadEmailMessageBack({required this.email});

  @Email(message: 'local', messageBack: true)
  final String email;
}
''';

const String conflictingNotNullMessageBackModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class BadNameMessageBack {
  BadNameMessageBack({required this.name});

  @NotNull(message: 'local', messageBack: true)
  final String name;
}
''';

const String annotatedWithMemberEnumModelSource = '''
import 'package:fombok/fombok.dart';

@FombokEnum()
enum OrderState { pendingPayment, active, awaitingReview, fombokUnknown }
''';

const String enumAnnotationOnClassModel = '''
import 'package:fombok/fombok.dart';

@FombokEnum()
class BrokenState {
  BrokenState({required this.name});

  final String name;
}
''';

void main() {
  late IsolatedFombokProject project;

  setUpAll(() async {
    project = await IsolatedFombokProject.create(label: 'generation');
    final baseline = await project.generate();
    expect(
      baseline.succeeded,
      isTrue,
      reason:
          'The baseline generation of the isolated project failed, so no '
          'generation behaviour can be tested.\n${baseline.describe}',
    );
  });

  tearDownAll(() async {
    await project.dispose();
  });

  setUp(() {
    // Every test starts from the configuration and the files of this package,
    // so the order of the tests in this file does not matter.
    project.restoreConfig();
    project.delete('lib/example/broken_customer.dart');
    project.delete('lib/example/broken_order.dart');
    project.delete('lib/example/broken_box.dart');
    project.delete('lib/example/broken_person.dart');
    project.delete('lib/example/customer_model.dart');
    project.delete('lib/example/order_state.dart');
    project.delete('lib/example/broken_pattern.dart');
    project.delete('lib/example/empty_pattern.dart');
    project.delete('lib/example/enum_annotation_on_class.dart');
    project.delete('lib/example/loose_model.dart');
    project.delete('lib/example/message_back_model.dart');
    project.delete('lib/example/dynamic_rule_model.dart');
    project.delete('lib/example/phone_options_model.dart');
    project.delete('lib/example/ambiguous_pattern.dart');
    project.delete('lib/example/control_message.dart');
    project.delete('lib/example/broken_locale_field.dart');
    project.delete('lib/example/conflicting_email_message_back.dart');
    project.delete('lib/example/conflicting_notnull_message_back.dart');
    project.delete('lib/example/override_target.dart');
    project.delete('lib/example/money_currency_injection.dart');
    project.delete('lib/example/nested_pattern.dart');
    project.delete('lib/example/manifest_probe.dart');
    project.delete('lib/example/syntax_broken.dart');
    project.delete('lib/example/calendar_model.dart');
    project.delete('lib/example/calendar_bad_database.dart');
    project.delete('lib/example/calendar_bad_locale.dart');
    project.delete('lib/example/calendar_bad_color.dart');
    project.delete('lib/example/calendar_datetime_graphic.dart');
    project.delete('lib/example/translated_model.dart');
    project.delete('lib/example/bad_translations_model.dart');
    project.delete('fombok_translations.yaml');
    project.delete('lib/fombok_generated/translations');
    project.delete('.dart_tool/fombok/build-diary.json');
  });

  void enableOnly(List<IsolatedClassEntry> entries) =>
      project.writeConfig(entries: entries);

  group('field descriptors are generated from the annotations (0035)', () {
    test('an invalid or empty @Pattern stops the generation', () async {
      project.write('lib/example/broken_pattern.dart', invalidPatternModel);
      project.write('lib/example/empty_pattern.dart', emptyPatternModel);
      enableOnly(const <IsolatedClassEntry>[
        IsolatedClassEntry(path: 'lib/example/broken_pattern.dart'),
        IsolatedClassEntry(path: 'lib/example/empty_pattern.dart'),
      ]);

      final result = await project.generate();

      expect(result.succeeded, isFalse);
      expect(result.output, contains('@Pattern'));
      expect(
        project.hasGenerated(
          'validations/example__broken_pattern.generated.dart',
        ),
        isFalse,
      );
    });

    test(
      'a correctly typed model emits one descriptor per annotated field',
      () async {
        project.write('lib/example/customer_model.dart', validAnnotatedModel);
        enableOnly(const <IsolatedClassEntry>[
          IsolatedClassEntry(path: 'lib/example/customer_model.dart'),
        ]);

        final result = await project.generate();

        expect(result.succeeded, isTrue, reason: result.describe);
        final code = project.generatedText(
          'validations/example__customer_model.generated.dart',
        );
        expect(code, contains('FombokFieldDescriptor('));
        expect(code, contains("className: 'Customer'"));
        expect(code, contains("fieldName: 'cpf'"));
        expect(code, contains('type: FombokFieldType.cpf'));
        expect(code, contains('type: FombokFieldType.money'));
        expect(code, contains('type: FombokFieldType.date'));
        expect(code, contains('type: FombokFieldType.email'));
        expect(code, contains('optional: true'));
        expect(code, contains('inputFormatter: FombokCpfRule.formatInput'));
        expect(code, contains('parser: FombokCpfRule.parse'));
        expect(code, contains('outputFormatter: FombokCpfRule.formatOutput'));
        expect(code, contains('validator: FombokCpfRule.validate'));
        expect(code, contains("currency: 'BRL'"));
        expect(code, contains('scale: 2'));
        expect(code, contains("datePattern: 'dd/MM/yyyy'"));
        expect(code, contains("placeholder: '000.000.000-00'"));
        expect(code, contains("placeholder: '0,00'"));
        expect(code, contains("placeholder: 'dd/MM/yyyy'"));
        expect(code, contains("placeholder: 'fombok@email.com'"));
        expect(code, contains('FombokConstraint.notNull()'));
        expect(code, contains('FombokConstraint.size(min: 5, max: 120)'));
        expect(
          code,
          contains("  'Customer.cpf': "),
          reason: 'The descriptors are keyed by ClassName.fieldName.',
        );
        expect(
          code,
          contains('FombokFieldDescriptor>'),
          reason: 'The map of descriptors has to be emitted (0035).',
        );
      },
    );

    test('a binding on a field of the wrong type stops the generation', () async {
      project.write('lib/example/broken_customer.dart', cpfOnIntegerModel);
      enableOnly(const <IsolatedClassEntry>[
        IsolatedClassEntry(path: 'lib/example/broken_customer.dart'),
      ]);

      final result = await project.generate();

      expect(
        result.succeeded,
        isFalse,
        reason:
            'An int field annotated with @Cpf must stop the '
            'generation (decision 0035). The build output was:\n${result.output}',
      );
      expect(result.output, contains('lib/example/broken_customer.dart'));
      expect(result.output, contains('BrokenCustomer.cpf'));
      expect(result.output, contains('@Cpf'));
      expect(
        result.output,
        contains('String'),
        reason: 'The message has to name the expected type.',
      );
      expect(
        result.output,
        contains('int'),
        reason: 'The message has to name the type it found.',
      );
      expect(result.output, contains('remove the annotation'));
      expect(
        project.hasGenerated(
          'validations/example__broken_customer.generated.dart',
        ),
        isFalse,
        reason: 'No generated file may be written for a model that failed.',
      );
    });

    test('the money binding on a text field stops the generation', () async {
      project.write('lib/example/broken_order.dart', moneyOnTextModel);
      enableOnly(const <IsolatedClassEntry>[
        IsolatedClassEntry(path: 'lib/example/broken_order.dart'),
      ]);

      final result = await project.generate();

      expect(result.succeeded, isFalse, reason: result.output);
      expect(result.output, contains('BrokenOrder.total'));
      expect(result.output, contains('@Money'));
      expect(result.output, contains('FombokMoney'));
    });

    test(
      'the size constraint on a field that is not text or a list stops it',
      () async {
        project.write('lib/example/broken_box.dart', sizeOnIntegerModel);
        enableOnly(const <IsolatedClassEntry>[
          IsolatedClassEntry(path: 'lib/example/broken_box.dart'),
        ]);

        final result = await project.generate();

        expect(result.succeeded, isFalse, reason: result.output);
        expect(result.output, contains('BrokenBox.count'));
        expect(result.output, contains('@Size'));
      },
    );

    test('two type bindings on one field stop the generation', () async {
      project.write(
        'lib/example/broken_person.dart',
        twoBindingsOnOneFieldModel,
      );
      enableOnly(const <IsolatedClassEntry>[
        IsolatedClassEntry(path: 'lib/example/broken_person.dart'),
      ]);

      final result = await project.generate();

      expect(result.succeeded, isFalse, reason: result.output);
      expect(result.output, contains('BrokenPerson.document'));
      expect(result.output, contains('@Cpf'));
      expect(result.output, contains('@Cnpj'));
    });

    test(
      'an annotated field outside @FombokModel stops the generation',
      () async {
        project.write('lib/example/loose_model.dart', noModelAnnotationModel);
        enableOnly(const <IsolatedClassEntry>[
          IsolatedClassEntry(path: 'lib/example/loose_model.dart'),
        ]);

        final result = await project.generate();

        expect(result.succeeded, isFalse, reason: result.output);
        expect(result.output, contains('lib/example/loose_model.dart'));
        expect(result.output, contains('LooseModel'));
        expect(result.output, contains('@FombokModel'));
        expect(result.output, contains('Fombok managed model'));
        expect(
          project.hasGenerated(
            'validations/example__loose_model.generated.dart',
          ),
          isFalse,
        );
      },
    );

    test(
      'messageBack and @MessageBack are emitted in the descriptor',
      () async {
        project.write('lib/example/message_back_model.dart', messageBackModel);
        enableOnly(const <IsolatedClassEntry>[
          IsolatedClassEntry(path: 'lib/example/message_back_model.dart'),
        ]);

        final result = await project.generate();
        expect(result.succeeded, isTrue, reason: result.describe);
        final code = project.generatedText(
          'validations/example__message_back_model.generated.dart',
        );
        expect(code, contains('messageBack: true'));
        expect(code, contains('messageBackAll: true'));
        expect(
          code,
          contains('FombokConstraint.notNull(messageBack: true)'),
          reason: 'The constraint carries its own messageBack marker (0068).',
        );
        expect(code, contains("message: 'CPF local'"));
        expect(code, contains("'MessageBackModel.email':"));
        expect(code, contains("'MessageBackModel.cpf':"));
        expect(code, contains("'MessageBackModel.name':"));
        expect(code, contains("'MessageBackModel.phone':"));
        expect(
          RegExp(r'FombokFieldDescriptor\(').allMatches(code).length,
          4,
          reason: '@MessageBack alone still emits one descriptor.',
        );
      },
    );

    test('dynamic localeField and currencyField are emitted in the '
        'descriptor', () async {
      project.write('lib/example/dynamic_rule_model.dart', dynamicRuleModel);
      enableOnly(const <IsolatedClassEntry>[
        IsolatedClassEntry(path: 'lib/example/dynamic_rule_model.dart'),
      ]);

      final result = await project.generate();
      expect(result.succeeded, isTrue, reason: result.describe);
      final code = project.generatedText(
        'validations/example__dynamic_rule_model.generated.dart',
      );
      expect(code, contains("localeField: 'locale'"));
      expect(code, contains("currencyField: 'currency'"));
      expect(
        RegExp(r"localeField: 'locale'").allMatches(code).length,
        2,
        reason: 'phone and date reference the locale field',
      );
    });

    test('a localeField naming a missing field stops the generation', () async {
      project.write(
        'lib/example/broken_locale_field.dart',
        brokenLocaleFieldModel,
      );
      enableOnly(const <IsolatedClassEntry>[
        IsolatedClassEntry(path: 'lib/example/broken_locale_field.dart'),
      ]);

      final result = await project.generate();
      expect(result.succeeded, isFalse);
      expect(result.output, contains('localeField'));
      expect(result.output, contains('missingLocale'));
      expect(result.output, contains('BrokenLocaleField.phone'));
      expect(
        project.hasGenerated(
          'validations/example__broken_locale_field.generated.dart',
        ),
        isFalse,
      );
    });

    test(
      '@Phone ddi, ddd and type options are emitted in the descriptor',
      () async {
        project.write(
          'lib/example/phone_options_model.dart',
          phoneOptionsModel,
        );
        enableOnly(const <IsolatedClassEntry>[
          IsolatedClassEntry(path: 'lib/example/phone_options_model.dart'),
        ]);

        final result = await project.generate();
        expect(result.succeeded, isTrue, reason: result.describe);
        final code = project.generatedText(
          'validations/example__phone_options_model.generated.dart',
        );
        expect(code, contains('phoneDdi: true'));
        expect(code, contains('phoneType: FombokPhoneType.mobile'));
        expect(code, contains('phoneDdd: false'));
        expect(code, contains('phoneType: FombokPhoneType.landline'));
        expect(code, contains('ddi: true'));
        expect(code, contains('ddd: false'));
        expect(code, contains('type: FombokPhoneType.mobile'));
        expect(code, contains("placeholder: '+00 (00) 00000-0000'"));
        expect(code, contains("placeholder: '0000-0000'"));
      },
    );

    test('an ambiguous repetition pattern stops the generation', () async {
      project.write(
        'lib/example/ambiguous_pattern.dart',
        ambiguousPatternModel,
      );
      enableOnly(const <IsolatedClassEntry>[
        IsolatedClassEntry(path: 'lib/example/ambiguous_pattern.dart'),
      ]);
      final result = await project.generate();
      expect(result.succeeded, isFalse);
      expect(result.output, contains('lib/example/ambiguous_pattern.dart'));
      expect(result.output, contains('AmbiguousPattern.value'));
      expect(result.output, contains('@Pattern'));
      expect(result.output, contains('ambiguous repetition'));
      expect(result.output, contains('Rewrite the pattern'));
      expect(
        project.hasGenerated(
          'validations/example__ambiguous_pattern.generated.dart',
        ),
        isFalse,
      );
    });

    test('a carriage return and a control character in a message are escaped '
        'in the generated literal', () async {
      project.write('lib/example/control_message.dart', controlMessageModel);
      enableOnly(const <IsolatedClassEntry>[
        IsolatedClassEntry(path: 'lib/example/control_message.dart'),
      ]);
      final result = await project.generate();
      expect(result.succeeded, isTrue, reason: result.describe);
      final code = project.generatedText(
        'validations/example__control_message.generated.dart',
      );
      expect(code, contains(r"message: 'line1\rline2\u0001'"));
      expect(code, isNot(contains('\r\n')));
    });

    test('message and messageBack true on a type annotation is an error', () async {
      project.write(
        'lib/example/conflicting_email_message_back.dart',
        conflictingEmailMessageBackModel,
      );
      enableOnly(const <IsolatedClassEntry>[
        IsolatedClassEntry(
          path: 'lib/example/conflicting_email_message_back.dart',
        ),
      ]);

      final result = await project.generate();
      expect(result.succeeded, isFalse);
      expect(
        result.output,
        contains('lib/example/conflicting_email_message_back.dart'),
      );
      expect(result.output, contains('BadEmailMessageBack.email'));
      expect(result.output, contains('@Email'));
      expect(result.output, contains('message'));
      expect(result.output, contains('messageBack'));
      expect(result.output, contains('not both'));
      expect(
        project.hasGenerated(
          'validations/example__conflicting_email_message_back.generated.dart',
        ),
        isFalse,
      );
    });

    test('message and messageBack true on a constraint is an error', () async {
      project.write(
        'lib/example/conflicting_notnull_message_back.dart',
        conflictingNotNullMessageBackModel,
      );
      enableOnly(const <IsolatedClassEntry>[
        IsolatedClassEntry(
          path: 'lib/example/conflicting_notnull_message_back.dart',
        ),
      ]);

      final result = await project.generate();
      expect(result.succeeded, isFalse);
      expect(result.output, contains('BadNameMessageBack.name'));
      expect(result.output, contains('@NotNull'));
      expect(result.output, contains('message'));
      expect(result.output, contains('messageBack'));
      expect(result.output, contains('not both'));
    });
  });

  group('generated text safety and pattern limits (0069)', () {
    test('a malicious override with a quote stops the generation', () async {
      project.write('lib/example/override_target.dart', overrideTargetModel);
      project.writeConfig(
        entries: const <IsolatedClassEntry>[
          IsolatedClassEntry(
            path: 'lib/example/override_target.dart',
            override: <String, String>{
              'name': "x', final String injected = 'pwned'; //",
            },
          ),
        ],
      );
      final result = await project.generate();
      expect(result.succeeded, isFalse);
      expect(result.output, contains('override'));
      expect(result.output, contains('quotes'));
      expect(result.output, contains('control'));
      expect(result.output, contains('plain text'));
      expect(
        project.hasGenerated('models/example__override_target.generated.dart'),
        isFalse,
      );
    });

    test(
      'a dollar and backslash in an override are escaped in the generated key',
      () async {
        project.write('lib/example/override_target.dart', overrideTargetModel);
        project.writeConfig(
          entries: const <IsolatedClassEntry>[
            IsolatedClassEntry(
              path: 'lib/example/override_target.dart',
              override: <String, String>{'name': r'x\y$z'},
            ),
          ],
        );
        final result = await project.generate();
        expect(result.succeeded, isTrue, reason: result.describe);
        final code = project.generatedText(
          'models/example__override_target.generated.dart',
        );
        expect(code, contains(r"key: 'x\\y\$z'"));
      },
    );

    test('a dollar in the money currency is escaped in the hook', () async {
      project.write(
        'lib/example/money_currency_injection.dart',
        moneyCurrencyInjectionModel,
      );
      project.writeConfig(entries: const <IsolatedClassEntry>[]);
      final result = await project.generate();
      expect(result.succeeded, isTrue, reason: result.describe);
      final models = project.generatedText(
        'models/example__money_currency_injection.generated.dart',
      );
      expect(models, contains(r"const FombokMoneyHook(currency: '\$X')"));
      final validations = project.generatedText(
        'validations/example__money_currency_injection.generated.dart',
      );
      expect(validations, contains(r"currency: '\$X'"));
    });

    test('a nested quantifier pattern stops the generation', () async {
      project.write('lib/example/nested_pattern.dart', nestedPatternModel);
      project.writeConfig(entries: const <IsolatedClassEntry>[]);
      final result = await project.generate();
      expect(result.succeeded, isFalse);
      expect(result.output, contains('lib/example/nested_pattern.dart'));
      expect(result.output, contains('NestedPattern.value'));
      expect(result.output, contains('@Pattern'));
      expect(result.output, contains('nested quantifier'));
      expect(result.output, contains('Rewrite the pattern'));
      expect(
        project.hasGenerated(
          'validations/example__nested_pattern.generated.dart',
        ),
        isFalse,
      );
    });
  });

  group('enum codec generation and the override map (0041)', () {
    test(
      'the default wire values are UPPER_SNAKE in the generated text',
      () async {
        project.write('lib/example/order_state.dart', enumModelSource);
        enableOnly(const <IsolatedClassEntry>[
          IsolatedClassEntry(path: 'lib/example/order_state.dart'),
        ]);

        final result = await project.generate();

        expect(result.succeeded, isTrue, reason: result.describe);
        final code = project.generatedText(
          'enums/example__order_state.generated.dart',
        );
        expect(code, contains("'PENDING_PAYMENT': OrderState.pendingPayment"));
        expect(code, contains("'ACTIVE': OrderState.active"));
        expect(code, contains("'AWAITING_REVIEW': OrderState.awaitingReview"));
        expect(code, contains('unknown: OrderState.fombokUnknown'));
        expect(code, contains('extends FombokEnumMapper<OrderState>'));
        expect(code, contains('static OrderState fromWire(Object? value)'));
        expect(code, contains('static String? toWire(OrderState value)'));
        expect(code, contains('fombokWireName'));
        expect(code, contains('R when<R>({'));
        expect(
          code,
          contains('required R Function(String? raw) fombokUnknown,'),
        );
        expect(code, contains('case OrderState.fombokUnknown:'));
      },
    );

    test(
      'the override map of fombok.yaml replaces the default transform',
      () async {
        project.write('lib/example/order_state.dart', enumModelSource);
        enableOnly(const <IsolatedClassEntry>[
          IsolatedClassEntry(
            path: 'lib/example/order_state.dart',
            override: const <String, String>{
              'pendingPayment': 'awaiting_settlement',
            },
          ),
        ]);

        final result = await project.generate();

        expect(result.succeeded, isTrue, reason: result.describe);
        final code = project.generatedText(
          'enums/example__order_state.generated.dart',
        );
        expect(
          code,
          contains("'awaiting_settlement': OrderState.pendingPayment"),
          reason: 'The override of fombok.yaml has to reach the codec (0041).',
        );
        expect(
          code,
          isNot(contains("'PENDING_PAYMENT': OrderState.pendingPayment")),
          reason:
              'The override replaces the default transform, it does not add '
              'a second wire value.',
        );
        expect(
          code,
          contains("'ACTIVE': OrderState.active"),
          reason: 'The members without an override keep the default.',
        );
      },
    );

    test(
      'an override that names a member which does not exist is an error',
      () async {
        project.write('lib/example/order_state.dart', enumModelSource);
        enableOnly(const <IsolatedClassEntry>[
          IsolatedClassEntry(
            path: 'lib/example/order_state.dart',
            override: const <String, String>{'cancelled': 'CANCELLED'},
          ),
        ]);

        final result = await project.generate();

        expect(result.succeeded, isFalse, reason: result.output);
        expect(
          result.output,
          contains('cancelled'),
          reason: 'The message has to name the key that does not exist.',
        );
        expect(result.output, contains('lib/example/order_state.dart'));
        expect(result.output, contains('fombok.yaml'));
      },
    );

    test('an empty override wire value is an error', () async {
      project.write('lib/example/order_state.dart', enumModelSource);
      enableOnly(const <IsolatedClassEntry>[
        IsolatedClassEntry(
          path: 'lib/example/order_state.dart',
          override: const <String, String>{'pendingPayment': '   '},
        ),
      ]);

      final result = await project.generate();

      expect(result.succeeded, isFalse, reason: result.output);
      expect(result.output, contains('pendingPayment'));
      expect(result.output, contains('empty'));
    });

    test('two members landing on the same wire value is an error', () async {
      project.write('lib/example/order_state.dart', enumModelSource);
      enableOnly(const <IsolatedClassEntry>[
        IsolatedClassEntry(
          path: 'lib/example/order_state.dart',
          override: const <String, String>{
            'pendingPayment': 'SAME',
            'active': 'SAME',
          },
        ),
      ]);

      final result = await project.generate();

      expect(result.succeeded, isFalse, reason: result.output);
      expect(
        result.output,
        contains('SAME'),
        reason: 'The message has to name the wire value that clashes.',
      );
      expect(
        result.output,
        anyOf(contains('pendingPayment'), contains('active')),
        reason: 'The message has to name the members that clash.',
      );
    });

    test('an enum without the fombokUnknown member is an error', () async {
      project.write(
        'lib/example/order_state.dart',
        'enum OrderState { pendingPayment, active }',
      );
      enableOnly(const <IsolatedClassEntry>[
        IsolatedClassEntry(path: 'lib/example/order_state.dart'),
      ]);

      final result = await project.generate();

      expect(result.succeeded, isFalse, reason: result.output);
      expect(result.output, contains('OrderState'));
      expect(
        result.output,
        contains('fombokUnknown'),
        reason:
            'Decision 0041 requires the member, so the message has to '
            'name it.',
      );
      expect(result.output, contains('@FombokEnum'));
      expect(result.output, contains('add the file to exclude'));
    });

    test(
      '@FombokEnum without fombokUnknown generates the open codec (0065)',
      () async {
        project.write('lib/example/order_state.dart', openEnumModelSource);
        enableOnly(const <IsolatedClassEntry>[
          IsolatedClassEntry(path: 'lib/example/order_state.dart'),
        ]);

        final result = await project.generate();

        expect(result.succeeded, isTrue, reason: result.describe);
        final code = project.generatedText(
          'enums/example__order_state.generated.dart',
        );
        expect(code, contains('extends FombokOpenEnumMapper<OrderState>'));
        expect(code, contains("'PENDING_PAYMENT': OrderState.pendingPayment"));
        expect(code, contains("'ACTIVE': OrderState.active"));
        expect(code, contains("'AWAITING_REVIEW': OrderState.awaitingReview"));
        expect(
          code,
          isNot(contains('unknown: OrderState.')),
          reason: 'The open codec has no unknown member (0065).',
        );
        expect(code, contains('static OrderState? fromWire(Object? value)'));
        expect(code, contains('static String? toWire(OrderState? value)'));
        expect(code, contains('on OrderState? {'));
        expect(
          code,
          contains('required R Function(String? raw) fombokUnknown,'),
        );
        expect(code, contains('fombokUnknown('));
      },
    );

    test(
      '@FombokEnum with fombokUnknown keeps the closed fallback (0041)',
      () async {
        project.write(
          'lib/example/order_state.dart',
          annotatedWithMemberEnumModelSource,
        );
        enableOnly(const <IsolatedClassEntry>[
          IsolatedClassEntry(path: 'lib/example/order_state.dart'),
        ]);

        final result = await project.generate();

        expect(result.succeeded, isTrue, reason: result.describe);
        final code = project.generatedText(
          'enums/example__order_state.generated.dart',
        );
        expect(code, contains('extends FombokEnumMapper<OrderState>'));
        expect(code, contains('unknown: OrderState.fombokUnknown'));
        expect(
          code,
          contains('required R Function(String? raw) fombokUnknown,'),
        );
      },
    );

    test('@FombokEnum on a class is a readable generation error', () async {
      project.write(
        'lib/example/enum_annotation_on_class.dart',
        enumAnnotationOnClassModel,
      );
      enableOnly(const <IsolatedClassEntry>[
        IsolatedClassEntry(path: 'lib/example/enum_annotation_on_class.dart'),
      ]);

      final result = await project.generate();

      expect(result.succeeded, isFalse, reason: result.output);
      expect(result.output, contains('@FombokEnum'));
      expect(result.output, contains('BrokenState'));
      expect(result.output, contains('enum'));
      expect(result.output, contains('only valid on an enum'));
    });
  });
  _extraTests();
}

const String parametrizedModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class Contact {
  Contact({
    required this.id,
    this.email,
    this.total,
    this.phone,
    this.postalCode,
    this.born,
    this.ssn,
    this.cnpj,
  });

  final String id;

  @Email()
  final String? email;

  @Money(currency: 'USD', scale: 2)
  final FombokMoney? total;

  @Phone(locale: 'en', optional: true)
  final String? phone;

  @PostalCode(locale: 'en', optional: true)
  final String? postalCode;

  @Date(pattern: 'MM/dd/yyyy', optional: true)
  final FombokLocalDate? born;

  @Ssn(optional: true)
  final String? ssn;

  @Cnpj(optional: true)
  final String? cnpj;
}
''';

const String localeDateAndDocumentsModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class LocaleData {
  LocaleData({
    required this.br,
    required this.en,
    required this.es,
    required this.fr,
    required this.ja,
    required this.zh,
    required this.iso,
    required this.cpf,
    required this.cnpj,
    required this.phone,
    required this.cep,
    required this.ssn,
    required this.ein,
    required this.dni,
    required this.nie,
    required this.siren,
    required this.siret,
    required this.jp,
    required this.cn,
    required this.email,
  });

  @Date(locale: 'pt-BR')
  final FombokLocalDate br;

  @Date(locale: 'en')
  final FombokLocalDate en;

  @Date(locale: 'es')
  final FombokLocalDate es;

  @Date(locale: 'fr')
  final FombokLocalDate fr;

  @Date(locale: 'ja')
  final FombokLocalDate ja;

  @Date(locale: 'zh')
  final FombokLocalDate zh;

  @Date(pattern: 'yyyy-MM-dd', locale: 'en')
  final FombokLocalDate iso;

  @Cpf()
  final String cpf;

  @Cnpj()
  final String cnpj;

  @Phone(locale: 'en')
  final String phone;

  @PostalCode(locale: 'ja')
  final String cep;

  @Ssn()
  final String ssn;

  @Ein()
  final String ein;

  @Dni()
  final String dni;

  @Nie()
  final String nie;

  @Siren()
  final String siren;

  @Siret()
  final String siret;

  @JpCorporateNumber()
  final String jp;

  @CnUnifiedSocialCreditCode()
  final String cn;

  @Email()
  final String email;
}
''';

const String badLocaleDateModel = '''
import 'package:fombok/fombok.dart';

@FombokModel()
class BadLocaleDate {
  BadLocaleDate({required this.date});

  @Date(locale: 'de')
  final FombokLocalDate date;
}
''';

void _extraTests() {
  late IsolatedFombokProject project;
  setUpAll(() async {
    project = await IsolatedFombokProject.create(label: 'generation_extra');
    final baseline = await project.generate();
    expect(baseline.succeeded, isTrue, reason: baseline.describe);
  });
  tearDownAll(() async {
    await project.dispose();
  });
  setUp(() {
    project.restoreConfig();
    project.delete('lib/example/translated_model.dart');
    project.delete('lib/example/bad_translations_model.dart');
    project.delete('fombok_translations.yaml');
    project.delete('lib/fombok_generated/translations');
    project.delete('lib/example/contact_model.dart');
    project.delete('lib/example/status_only.dart');
    project.delete('lib/example/body_client.dart');
    project.delete('lib/example/locale_data_model.dart');
    project.delete('lib/example/bad_locale_date.dart');
    project.delete('lib/example/manifest_probe.dart');
    project.delete('lib/example/broken_customer.dart');
    project.delete('lib/example/syntax_broken.dart');
    project.delete('.dart_tool/fombok/build-diary.json');
  });

  test(
    'field override, money hook and attribute wrappers are generated',
    () async {
      project.write('lib/example/contact_model.dart', parametrizedModel);
      project.writeConfig(
        entries: const <IsolatedClassEntry>[
          IsolatedClassEntry(
            path: 'lib/example/contact_model.dart',
            override: <String, String>{'email': 'emailAddress'},
          ),
        ],
      );
      final result = await project.generate();
      expect(result.succeeded, isTrue, reason: result.describe);
      final modelsCode = project.generatedText(
        'models/example__contact_model.generated.dart',
      );
      final code = project.generatedText(
        'validations/example__contact_model.generated.dart',
      );
      expect(modelsCode, contains("key: 'emailAddress'"));
      expect(modelsCode, contains("const FombokMoneyHook(currency: 'USD')"));
      expect(code, contains("locale: 'en'"));
      expect(code, contains("currency: 'USD'"));
      expect(code, contains("pattern: 'MM/dd/yyyy'"));
      expect(code, contains("placeholder: '(000) 000-0000'"));
      expect(code, contains("placeholder: '00000'"));
      expect(code, contains("placeholder: '0.00'"));
      expect(code, contains('FombokSsnRule'));
      expect(code, contains('FombokPostalCodeRule'));
    },
    timeout: generationTestTimeout,
  );

  test(
    'an enum-only file is discovered automatically and gets its codec',
    () async {
      project.write(
        'lib/example/status_only.dart',
        'enum StatusOnly { active, pendingPayment, fombokUnknown }\n',
      );
      project.writeConfig(entries: const <IsolatedClassEntry>[]);
      final result = await project.generate();
      expect(result.succeeded, isTrue, reason: result.describe);
      expect(
        project.hasGenerated('enums/example__status_only.generated.dart'),
        isTrue,
        reason:
            'A file that only declares a public enum must be generated '
            'without a classes entry (decision 0060).',
      );
      final code = project.generatedText(
        'enums/example__status_only.generated.dart',
      );
      expect(code, contains('class ExampleStatusOnlyStatusOnlyFombokCodec'));
      expect(code, contains("'PENDING_PAYMENT': StatusOnly.pendingPayment"));
      expect(code, contains('unknown: StatusOnly.fombokUnknown'));
    },
    timeout: generationTestTimeout,
  );

  test('a FombokApi client generates the implementation and routes a mapped model body through toMap', () async {
    project.write('lib/example/body_client.dart', '''
import 'package:fombok/fombok.dart';

import 'user_model.dart';

@FombokApi()
abstract class BodyApi {
  @POST('/users')
  Future<User> create(@Body() User body);
}
''');
    project.writeConfig(entries: const <IsolatedClassEntry>[]);
    final result = await project.generate();
    expect(result.succeeded, isTrue, reason: result.describe);
    expect(
      result.output,
      isNot(contains('must provide a `toJson()` method')),
      reason:
          'A Fombok mapped @Body model must not trigger the generator '
          'warning; Fombok routes it through the generated toMap.',
    );
    final code = project.generatedText(
      'api/example__body_client.generated.dart',
    );
    expect(code, contains('class BodyApiFombokClient implements BodyApi'));
    expect(code, contains('final _data = body.toMap();'));
  }, timeout: generationTestTimeout);

  test(
    'Date derives the mask from the locale and all document annotations export',
    () async {
      project.write(
        'lib/example/locale_data_model.dart',
        localeDateAndDocumentsModel,
      );
      project.writeConfig(entries: const <IsolatedClassEntry>[]);
      final result = await project.generate();
      expect(result.succeeded, isTrue, reason: result.describe);
      final code = project.generatedText(
        'validations/example__locale_data_model.generated.dart',
      );
      expect(code, contains("datePattern: 'dd/MM/yyyy'"));
      expect(code, contains("datePattern: 'MM/dd/yyyy'"));
      expect(code, contains("datePattern: 'yyyy/MM/dd'"));
      expect(code, contains("datePattern: 'yyyy-MM-dd'"));
      expect(code, contains("pattern: 'MM/dd/yyyy'"));
      expect(code, contains("pattern: 'yyyy/MM/dd'"));
      expect(code, contains("pattern: 'yyyy-MM-dd'"));
      for (final type in const [
        'FombokFieldType.cpf',
        'FombokFieldType.cnpj',
        'FombokFieldType.phone',
        'FombokFieldType.postalCode',
        'FombokFieldType.ssn',
        'FombokFieldType.ein',
        'FombokFieldType.dni',
        'FombokFieldType.nie',
        'FombokFieldType.siren',
        'FombokFieldType.siret',
        'FombokFieldType.jpCorporateNumber',
        'FombokFieldType.cnUnifiedSocialCreditCode',
        'FombokFieldType.email',
        'FombokFieldType.date',
      ]) {
        expect(code, contains(type), reason: '$type must be generated');
      }
      expect(code, contains("locale: 'en'"));
      expect(code, contains("locale: 'ja'"));
    },
    timeout: generationTestTimeout,
  );

  test('Date rejects a locale outside the six', () async {
    project.write('lib/example/bad_locale_date.dart', badLocaleDateModel);
    project.writeConfig(entries: const <IsolatedClassEntry>[]);
    final result = await project.generate();
    expect(result.succeeded, isFalse);
    expect(result.output, contains('@Date'));
    expect(result.output, contains('"de"'));
  }, timeout: generationTestTimeout);

  test('generate.client false writes no client implementation', () async {
    project.write('fombok.yaml', '''
version: 1
classes:
  - path: lib/example/user_model.dart
    yes: true
  - path: lib/example/user_client.dart
    yes: true
exclude:
  - lib/src
generate:
  folder: lib/fombok_generated
  mix: false
  client: false
generated_files_visible: false
''');
    final result = await project.generate();
    expect(result.succeeded, isTrue, reason: result.describe);
    final code = project.generatedText(
      'api/example__user_client.generated.dart',
    );
    expect(code, isNot(contains('class UserApiFombokClient')));
    expect(code, contains('generate.client: false'));
  }, timeout: generationTestTimeout);

  test('the builder writes the discovery manifest before the exclude list '
      '(0083)', () async {
    project.write('lib/example/manifest_probe.dart', '''
class ManifestProbe {
  ManifestProbe({required this.id});
  final String id;
}
''');
    final result = await project.generate();
    expect(result.succeeded, isTrue, reason: result.describe);
    final manifestFile = File(
      project.path('.dart_tool/fombok/discovered.json'),
    );
    expect(manifestFile.existsSync(), isTrue);
    final decoded =
        jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>;
    expect(decoded['version'], 1);
    final files = (decoded['files'] as List<dynamic>).cast<String>();
    expect(files, contains('lib/example/manifest_probe.dart'));
    expect(files, contains('lib/example/order_model.dart'));
    expect(
      files,
      contains('lib/src/config/fombok_config.dart'),
      reason:
          'The manifest holds every eligible file before the exclude list of '
          'fombok.yaml, so the watcher applies the current configuration.',
    );
    expect(
      files.any((path) => path.startsWith('lib/fombok_generated/')),
      isFalse,
    );
    expect(
      files.any(
        (path) => path.endsWith('.g.dart') || path.endsWith('.generated.dart'),
      ),
      isFalse,
    );
    expect(
      project.hasGenerated('models/example__manifest_probe.generated.dart'),
      isTrue,
      reason: 'The new model is still generated.',
    );
  }, timeout: generationTestTimeout);

  test('a syntax error writes the structured build diary and fails the build '
      '(0084)', () async {
    project.write('lib/example/syntax_broken.dart', '''
class SyntaxBroken {
  SyntaxBroken({required this.name});
  final String name
}
''');
    final result = await project.generate();
    expect(result.succeeded, isFalse);
    expect(
      project.exists('.dart_tool/fombok/build-diary.json'),
      isTrue,
      reason: 'The source builder records SyntaxErrorInAssetException.',
    );
    final diary = jsonDecode(
      project.read('.dart_tool/fombok/build-diary.json'),
    ) as Map<String, dynamic>;
    expect(diary['version'], 1);
    expect(diary['ok'], isFalse);
    final errors = (diary['errors'] as List).cast<Map<String, dynamic>>();
    expect(errors, isNotEmpty);
    expect(errors.first['file'], 'lib/example/syntax_broken.dart');
    expect(errors.first['line'], isA<int>());
    expect(errors.first['column'], isA<int>());
    expect(errors.first['message'], isA<String>());
    expect((errors.first['message'] as String).isNotEmpty, isTrue);
  }, timeout: generationTestTimeout);

  test('a Fombok generation error writes the structured build diary '
      '(0084)', () async {
    project.write('lib/example/broken_customer.dart', cpfOnIntegerModel);
    final result = await project.generate();
    expect(result.succeeded, isFalse);
    expect(
      project.exists('.dart_tool/fombok/build-diary.json'),
      isTrue,
      reason: 'Both builders record FombokGenerationException.',
    );
    final diary = jsonDecode(
      project.read('.dart_tool/fombok/build-diary.json'),
    ) as Map<String, dynamic>;
    expect(diary['version'], 1);
    expect(diary['ok'], isFalse);
    final errors = (diary['errors'] as List).cast<Map<String, dynamic>>();
    expect(errors, isNotEmpty);
    expect(errors.first['file'], 'lib/example/broken_customer.dart');
    expect(errors.first['message'], contains('@Cpf'));
  }, timeout: generationTestTimeout);

  test('generate.translations false writes no translation file or code', () async {
    project.restoreConfig();
    project.delete('fombok_translations.yaml');
    final result = await project.generate();
    expect(result.succeeded, isTrue, reason: result.describe);
    expect(
      project.exists(
        'lib/fombok_generated/translations/fombok_translations.generated.dart',
      ),
      isFalse,
    );
    final registry = project.read('lib/fombok_generated/fombok_registry.dart');
    expect(registry, isNot(contains('fombokTranslations')));
    expect(
      registry,
      isNot(contains('translations/fombok_translations.generated.dart')),
    );
  }, timeout: generationTestTimeout);

  test('generate.translations true generates and updates the translation map', () async {
    project.writeConfig(
      entries: const <IsolatedClassEntry>[],
      translations: true,
    );
    project.write('fombok_translations.yaml', '''
en:
  "Email already in use": "Email already in use"
pt-BR:
  "Email already in use": "E-mail já está em uso"
es:
  "Email already in use": "El correo ya está en uso"
zh-Hans:
  "Email already in use": "邮箱已被使用"
''');
    final first = await project.generate();
    expect(first.succeeded, isTrue, reason: first.describe);
    const generatedPath =
        'lib/fombok_generated/translations/fombok_translations.generated.dart';
    expect(project.exists(generatedPath), isTrue);
    final code = project.read(generatedPath);
    expect(code, contains('fombokTranslationsMap'));
    expect(code, contains('"Email already in use": "E-mail já está em uso"'));
    expect(
      code,
      contains('"Email already in use": "El correo ya está en uso"'),
    );
    expect(code, contains('"Email already in use": "邮箱已被使用"'));
    expect(code, contains('void fombokRegisterTranslations()'));
    final registry = project.read('lib/fombok_generated/fombok_registry.dart');
    expect(
      registry,
      contains('export "translations/fombok_translations.generated.dart";'),
    );
    expect(
      registry,
      contains('fombokTranslations.fombokRegisterTranslations();'),
    );

    project.write('fombok_translations.yaml', '''
pt-BR:
  "Email already in use": "E-mail em uso"
''');
    final second = await project.generate();
    expect(second.succeeded, isTrue, reason: second.describe);
    final updated = project.read(generatedPath);
    expect(updated, contains('"Email already in use": "E-mail em uso"'));
    expect(updated, isNot(contains('E-mail já está em uso')));
    expect(updated, isNot(contains('zh-Hans')));
  }, timeout: generationTestTimeout);

  test(
    'invalid fombok_translations.yaml stops with file, line and fix',
    () async {
      project.writeConfig(
        entries: const <IsolatedClassEntry>[],
        translations: true,
      );
      project.write('fombok_translations.yaml', 'pt-BR: [broken\n');
      final result = await project.generate();
      expect(result.succeeded, isFalse);
      expect(result.output, contains('fombok_translations.yaml'));
      expect(result.output, contains('line '));
      expect(result.output, contains('Fix the syntax'));
    },
    timeout: generationTestTimeout,
  );

  test('@Translations marks the descriptors of the class only', () async {
    project.writeConfig(entries: const <IsolatedClassEntry>[]);
    project.write('lib/example/translated_model.dart', '''
import 'package:fombok/fombok.dart';

@FombokModel()
@Translations()
class TranslatedModel {
  TranslatedModel({this.email});

  @MessageBack()
  @Email(optional: true)
  final String? email;
}

@FombokModel()
class PlainModel {
  PlainModel({this.email});

  @MessageBack()
  @Email(optional: true)
  final String? email;
}
''');
    final result = await project.generate();
    expect(result.succeeded, isTrue, reason: result.describe);
    final code = project.generatedText(
      'validations/example__translated_model.generated.dart',
    );
    expect(RegExp('translatesServerMessages: true').allMatches(code).length, 1);
    expect(code, contains("className: 'TranslatedModel'"));
    expect(code, contains("className: 'PlainModel'"));
  }, timeout: generationTestTimeout);

  test('@Translations without @FombokModel is a readable error', () async {
    project.writeConfig(entries: const <IsolatedClassEntry>[]);
    project.write('lib/example/bad_translations_model.dart', '''
import 'package:fombok/fombok.dart';

@Translations()
class NoModelClass {
  NoModelClass({this.email});

  @Email(optional: true)
  final String? email;
}
''');
    final result = await project.generate();
    expect(result.succeeded, isFalse);
    expect(result.output, contains('lib/example/bad_translations_model.dart'));
    expect(result.output, contains('@Translations'));
    expect(result.output, contains('@FombokModel'));
  }, timeout: generationTestTimeout);

  test('date annotation generates only date rule fields (0091)', () async {
    project.write('lib/example/calendar_model.dart', '''
import 'package:fombok/fombok.dart';

@FombokModel()
class CalendarModel {
  CalendarModel({required this.locale, this.calendarDate});

  final String locale;

  @Date(
    localeField: 'locale',
    message: 'Data inválida',
    optional: true,
  )
  final FombokLocalDate? calendarDate;
}
''');
    final result = await project.generate();
    expect(result.succeeded, isTrue, reason: result.describe);
    final code = project.generatedText(
      'validations/example__calendar_model.generated.dart',
    );
    expect(code, contains("datePattern: 'dd/MM/yyyy'"));
    expect(code, contains("localeField: 'locale'"));
    expect(code, contains("message: 'Data inválida'"));
    expect(code, isNot(contains('graphicCalendar')));
    expect(code, isNot(contains('calendarIcon')));
    expect(code, isNot(contains('calendarIconColor')));
    expect(code, isNot(contains('calendarLocale')));
    expect(code, isNot(contains('calendarBackgroundColor')));
    expect(code, isNot(contains('calendarArrowColor')));
    expect(code, isNot(contains('calendarFontColor')));
    expect(code, isNot(contains('calendarFontFamily')));
    expect(code, isNot(contains('calendarMarkStyle')));
    expect(code, isNot(contains('databaseType')));
  }, timeout: generationTestTimeout);
}
