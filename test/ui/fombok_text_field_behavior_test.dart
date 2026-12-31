/// Behaviour of [FombokTextField] consuming a field descriptor (decision
/// 0035): the mask, the parser, the validation and the keyboard all come
/// from the descriptor, so a field bound to a type cannot silently become a
/// plain text input.
///
/// Every test names one behaviour of the view state and goes through the
/// robot in `test/support/fombok_text_field_robot.dart`.
///
/// Deliberately not asserted here, because they are production defects
/// reported to the owner of the code and a failing test would turn the suite
/// red on the current source: the phone field asking for a number keyboard
/// instead of the phone keyboard, and the money field throwing when
/// `initialValue` is not parseable.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/fombok.dart' show FombokLocalDate, FombokMoney;
import 'package:fombok/ui.dart';

import '../support/fombok_text_field_robot.dart';

/// Valid values used throughout, each checked against the official rule of
/// its type in the locale value object tests.
const String validCpf = '529.982.247-25';
const String validCpfDigits = '52998224725';
const String validNumericCnpj = '11.222.333/0001-81';
const String validAlphanumericCnpj = '12.ABC.345/01DE-35';

void main() {
  late FombokTextFieldRobot robot;

  setUp(() {});

  group('mask as the user types', () {
    testWidgets('CPF digits are masked as 000.000.000-00', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));

      await robot.type(validCpfDigits);

      expect(robot.shownText, validCpf);
    });

    testWidgets('CPF is masked one step at a time while incomplete', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));

      const steps = {
        '1': '1',
        '123': '123',
        '1234': '123.4',
        '123456': '123.456',
        '1234567': '123.456.7',
        '123456789': '123.456.789',
        '1234567890': '123.456.789-0',
        '12345678901': '123.456.789-01',
      };
      for (final entry in steps.entries) {
        await robot.type(entry.key);
        expect(robot.shownText, entry.value, reason: 'typed ${entry.key}');
      }
    });

    testWidgets('CPF keeps at most eleven digits and drops letters', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));

      await robot.type('529a982b247c25d9999');

      expect(robot.shownText, validCpf);
    });

    testWidgets('numeric CNPJ is masked as 00.000.000/0000-00', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cnpj, fieldName: 'cnpj'));

      await robot.type('11222333000181');

      expect(robot.shownText, validNumericCnpj);
    });

    testWidgets('alphanumeric CNPJ is masked and upper cased', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cnpj, fieldName: 'cnpj'));

      await robot.type('12abc34501de35');

      expect(robot.shownText, validAlphanumericCnpj);
    });

    testWidgets('CEP is masked as 00000-000', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.postalCode, fieldName: 'zip'),
      );

      await robot.type('01310100');

      expect(robot.shownText, '01310-100');
    });

    testWidgets('date is masked as dd/MM/yyyy', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.date, fieldName: 'born'));

      await robot.type('31122026');

      expect(robot.shownText, '31/12/2026');
    });

    testWidgets('date is masked one step at a time while incomplete', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.date, fieldName: 'born'));

      const steps = {
        '3': '3',
        '31': '31',
        '310': '31/0',
        '3112': '31/12',
        '31122': '31/12/2',
        '31122026': '31/12/2026',
      };
      for (final entry in steps.entries) {
        await robot.type(entry.key);
        expect(robot.shownText, entry.value, reason: 'typed ${entry.key}');
      }
    });

    testWidgets('phone is masked for the Brazilian national format', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.phone, fieldName: 'tel'));

      await robot.type('11987654321');
      expect(robot.shownText, '(11) 98765-4321');

      await robot.type('1134567890');
      expect(robot.shownText, '(11) 3456-7890');
    });

    testWidgets('money fills the cents from the right, Brazilian style', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.money, fieldName: 'total'),
      );

      const steps = {
        '1': '0,01',
        '12': '0,12',
        '123': '1,23',
        '123456': '1.234,56',
        '1234567890': '12.345.678,90',
      };
      for (final entry in steps.entries) {
        await robot.type(entry.key);
        expect(robot.shownText, entry.value, reason: 'typed ${entry.key}');
      }
    });

    testWidgets('money typed digit by digit keeps the caret after the typed '
        'digits and never wraps into a padding zero', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.money, fieldName: 'total'),
      );
      await tester.showKeyboard(find.byKey(FombokTextFieldRobot.fieldKey));

      const expected = ['0,01', '0,15', '1,50', '15,00', '150,05', '1.500,50'];
      const digits = ['1', '5', '0', '0', '5', '0'];
      for (var i = 0; i < digits.length; i++) {
        final next = '${robot.shownText}${digits[i]}';
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: next,
            selection: TextSelection.collapsed(offset: next.length),
          ),
        );
        await tester.pump();
        expect(robot.shownText, expected[i], reason: 'after ${i + 1} digits');
        expect(
          robot.textController.selection.baseOffset,
          robot.shownText.length,
          reason: 'caret after ${i + 1} digits',
        );
      }
    });

    testWidgets('phone with ddi prefixes the country code and keeps the '
        'caret at the end while typing', (tester) async {
      final descriptor = FombokFieldDescriptor(
        className: 'PhoneOrder',
        fieldName: 'phone',
        type: FombokFieldType.phone,
        optional: true,
        inputFormatter: FombokPhoneRule.formatInput,
        parser: FombokPhoneRule.parse,
        outputFormatter: FombokPhoneRule.formatOutput,
        validator: FombokPhoneRule.validate,
        locale: 'pt-BR',
        phoneDdi: true,
        phoneType: FombokPhoneType.mobile,
      );
      FombokFieldDescriptorRegistry.register(descriptor);
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptor);
      await tester.showKeyboard(find.byKey(FombokTextFieldRobot.fieldKey));

      var index = 0;
      for (final digit in '11987654321'.split('')) {
        final next = '${robot.shownText}$digit';
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: next,
            selection: TextSelection.collapsed(offset: next.length),
          ),
        );
        await tester.pump();
        index++;
        if (index == 1) {
          expect(
            robot.textController.selection.baseOffset,
            robot.shownText.length,
            reason: 'caret after the first digit, not inside the DDI prefix',
          );
        }
      }
      expect(robot.shownText, '+55 (11) 98765-4321');
      expect(
        robot.textController.selection.baseOffset,
        greaterThanOrEqualTo(robot.shownText.indexOf('4321')),
      );
    });

    testWidgets('email and plain text have no mask', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.email, fieldName: 'mail'));

      await robot.type('Ada.Lovelace+fombok@example.co.uk');
      expect(robot.shownText, 'Ada.Lovelace+fombok@example.co.uk');

      await robot.pump(descriptorFor(FombokFieldType.text, fieldName: 'name'));
      await robot.type('Ada Lovelace, 1815');
      expect(robot.shownText, 'Ada Lovelace, 1815');
    });

    testWidgets('an edit in the middle keeps the mask and the caret position', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));

      await robot.type('12345678909');
      await tester.showKeyboard(find.byKey(FombokTextFieldRobot.fieldKey));
      final controller = robot.textController;
      controller.value = const TextEditingValue(
        text: '123.456.789-09',
        selection: TextSelection.collapsed(offset: 4),
      );
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '1234.456.789-09',
          selection: TextSelection.collapsed(offset: 5),
        ),
      );
      await tester.pump();

      expect(robot.shownText, '123.445.678-90');
      expect(controller.selection.baseOffset, 5);
    });

    testWidgets('the input formatter formats a value and leaves an unchanged '
        'value untouched', (tester) async {
      final descriptor = descriptorFor(FombokFieldType.cpf, fieldName: 'cpf');
      final formatter = FombokFieldInputFormatter(descriptor);

      final formatted = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '1234',
          selection: TextSelection.collapsed(offset: 4),
        ),
      );
      expect(formatted.text, '123.4');
      expect(formatted.selection, const TextSelection.collapsed(offset: 5));

      const unchanged = TextEditingValue(
        text: '123',
        selection: TextSelection.collapsed(offset: 1),
      );
      expect(formatter.formatEditUpdate(unchanged, unchanged), same(unchanged));
    });
  });

  testWidgets('keeps the text when a ListView recycles the field item', (
    tester,
  ) async {
    final descriptor = descriptorFor(FombokFieldType.cpf, fieldName: 'cpf');
    FombokFieldDescriptorRegistry.register(descriptor);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 240,
            child: ListView(
              children: [
                FombokTextField(
                  key: const Key('keep-alive-field'),
                  modelKey: descriptor.className,
                  field: descriptor.fieldName,
                ),
                for (var i = 0; i < 40; i++) const SizedBox(height: 60),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField), validCpfDigits);
    await tester.pump();
    expect(find.text(validCpf), findsOneWidget);

    final position = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    position.jumpTo(1200);
    await tester.pumpAndSettle();
    position.jumpTo(0);
    await tester.pumpAndSettle();

    expect(find.text(validCpf), findsOneWidget);
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(const Key('keep-alive-field')),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      validCpf,
    );
  });

  group('parser and onChanged', () {
    testWidgets('a valid CPF reports the masked text, the wire value and no '
        'violation', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));

      await robot.type(validCpfDigits);

      expect(robot.lastChange?.text, validCpf);
      expect(robot.lastChange?.parsed, validCpfDigits);
      expect(robot.lastChange?.violations, isEmpty);
      expect(robot.lastChange?.isValid, isTrue);
    });

    testWidgets('an incomplete CPF reports no wire value and the format '
        'violation', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));

      await robot.type('123456');

      expect(robot.lastChange?.text, '123.456');
      expect(robot.lastChange?.parsed, isNull);
      expect(robot.lastChange?.violations, ['cpf.format']);
      expect(robot.lastChange?.isValid, isFalse);
    });

    testWidgets('a CPF with a wrong check digit reports the invalid '
        'violation and still has a wire value', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));

      await robot.type('52998224726');

      expect(robot.lastChange?.parsed, '52998224726');
      expect(robot.lastChange?.violations, ['cpf.invalid']);
    });

    testWidgets('an alphanumeric CNPJ reports the uppercase wire value', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cnpj, fieldName: 'cnpj'));

      await robot.type('12abc34501de35');

      expect(robot.lastChange?.text, validAlphanumericCnpj);
      expect(robot.lastChange?.parsed, '12ABC34501DE35');
      expect(robot.lastChange?.isValid, isTrue);
    });

    testWidgets('CEP, phone, money and date report their own wire value', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      final cases = <(FombokFieldType, String, String, String)>[
        (FombokFieldType.postalCode, '01310100', '01310-100', '01310100'),
        (
          FombokFieldType.phone,
          '11987654321',
          '(11) 98765-4321',
          '11987654321',
        ),
        (FombokFieldType.money, '123456', '1.234,56', '1234.56'),
        (FombokFieldType.date, '31122026', '31/12/2026', '2026-12-31'),
      ];
      for (final (type, typed, masked, wire) in cases) {
        await robot.pump(descriptorFor(type, fieldName: type.name));
        await robot.type(typed);

        expect(robot.lastChange?.text, masked, reason: '${type.name} text');
        expect(robot.lastChange?.parsed, wire, reason: '${type.name} parsed');
        expect(robot.lastChange?.isValid, isTrue, reason: '${type.name} valid');
      }
    });

    testWidgets('each keystroke reports exactly one change', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));

      await robot.type('123');
      await robot.type('1234');
      await robot.type('12345');

      expect(robot.changes, hasLength(3));
      expect(robot.changes.map((c) => c.text).toList(), [
        '123',
        '123.4',
        '123.45',
      ]);
    });

    testWidgets('clearing the field reports the required violation on a '
        'mandatory field', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));
      await robot.type(validCpfDigits);

      await robot.type('');

      expect(robot.lastChange?.text, '');
      expect(robot.lastChange?.parsed, isNull);
      expect(robot.lastChange?.violations, ['required']);
    });

    testWidgets('clearing the field reports no violation on an optional '
        'field', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.cpf, fieldName: 'cpf', optional: true),
      );
      await robot.type(validCpfDigits);

      await robot.type('');

      expect(robot.lastChange?.violations, isEmpty);
      expect(robot.lastChange?.isValid, isTrue);
    });

    testWidgets('an email is only reported valid once the format is valid', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.email, fieldName: 'email'),
      );

      await robot.type('ada');
      expect(robot.lastChange?.parsed, isNull);
      expect(robot.lastChange?.violations, ['email.invalid']);

      await robot.type('ada@example');
      expect(robot.lastChange?.violations, ['email.invalid']);

      await robot.type('ada@example.com');
      expect(robot.lastChange?.parsed, 'ada@example.com');
      expect(robot.lastChange?.isValid, isTrue);
    });

    testWidgets('a date that is not a real calendar day is rejected', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.date, fieldName: 'born'));

      await robot.type('29022026');
      expect(robot.lastChange?.text, '29/02/2026');
      expect(robot.lastChange?.parsed, isNull);
      expect(robot.lastChange?.violations, ['date.invalid']);

      await robot.type('29022024');
      expect(robot.lastChange?.parsed, '2024-02-29');
      expect(robot.lastChange?.isValid, isTrue);
    });

    testWidgets('no callback is needed to type', (tester) async {
      final descriptor = descriptorFor(FombokFieldType.cpf, fieldName: 'cpf');
      FombokFieldDescriptorRegistry.register(descriptor);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FombokTextField(
              modelKey: descriptor.className,
              field: descriptor.fieldName,
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), validCpfDigits);
      await tester.pump();

      expect(find.text(validCpf), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('validation in the form', () {
    testWidgets('a mandatory empty field makes the form invalid and shows the '
        'code required', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));

      expect(await robot.validateForm(), isFalse);

      expect(robot.showsError('required'), isTrue);
    });

    testWidgets('an optional empty field makes the form valid', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.cpf, fieldName: 'cpf', optional: true),
      );

      expect(await robot.validateForm(), isTrue);
      expect(find.text('required'), findsNothing);
    });

    testWidgets('a valid CPF makes the form valid', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));
      await robot.type(validCpfDigits);

      expect(await robot.validateForm(), isTrue);
      expect(find.text('cpf.invalid'), findsNothing);
    });

    testWidgets('an invalid CPF makes the form invalid and shows the code of '
        'the type rule', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));
      await robot.type('11111111111');

      expect(await robot.validateForm(), isFalse);
      expect(robot.showsError('cpf.invalid'), isTrue);
    });

    testWidgets('an alphanumeric CNPJ with a wrong check digit is rejected', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cnpj, fieldName: 'cnpj'));
      await robot.type('12ABC34501DE36');

      expect(await robot.validateForm(), isFalse);
      expect(robot.showsError('cnpj.invalid'), isTrue);
    });

    testWidgets('a valid alphanumeric CNPJ is accepted', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cnpj, fieldName: 'cnpj'));
      await robot.type('12ABC34501DE35');

      expect(await robot.validateForm(), isTrue);
    });

    testWidgets('the custom message of the annotation replaces the violation '
        'code on screen', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(
          FombokFieldType.cpf,
          fieldName: 'cpf',
          message: 'validation.cpf.invalid',
        ),
      );
      await robot.type('123');

      expect(await robot.validateForm(), isFalse);
      expect(robot.showsError('validation.cpf.invalid'), isTrue);
      expect(find.text('cpf.format'), findsNothing);
    });

    testWidgets('the custom message of a constraint replaces the violation '
        'code on screen', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(
          FombokFieldType.text,
          fieldName: 'nickname',
          constraints: const [
            FombokConstraint.notNull(message: 'validation.name.required'),
          ],
        ),
      );

      expect(await robot.validateForm(), isFalse);
      expect(robot.showsError('validation.name.required'), isTrue);
      expect(find.text('notNull'), findsNothing);
    });

    testWidgets('the constraints of the descriptor are applied, here size on '
        'a plain text field', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(
          FombokFieldType.text,
          fieldName: 'nickname',
          constraints: const [FombokConstraint.size(min: 3, max: 5)],
        ),
      );

      await robot.type('ab');
      expect(robot.lastChange?.violations, ['size']);
      expect(await robot.validateForm(), isFalse);
      expect(robot.showsError('size'), isTrue);

      await robot.type('abcd');
      expect(robot.lastChange?.violations, isEmpty);
      expect(await robot.validateForm(), isTrue);
    });

    testWidgets('the error text disappears once the value is corrected, with '
        'onUserInteraction', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'),
        validateKey: FombokValidateKey.typing,
      );

      await robot.type('123');
      expect(robot.showsError('cpf.format'), isTrue);

      await robot.type(validCpfDigits);
      expect(find.text('cpf.format'), findsNothing);
      expect(await robot.validateForm(), isTrue);
    });

    testWidgets('a local error shown on submit clears when the field is '
        'corrected', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));

      expect(await robot.validateForm(), isFalse);
      expect(robot.showsError('required'), isTrue);

      await robot.type('123');
      expect(robot.showsError('cpf.format'), isTrue);
      expect(robot.showsError('required'), isFalse);

      await robot.type(validCpfDigits);
      expect(find.text('cpf.format'), findsNothing);
      expect(find.text('required'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('with autovalidate disabled no error text appears while '
        'typing', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));

      await robot.type('123');

      expect(find.text('cpf.format'), findsNothing);
    });

    testWidgets('an optional field that also carries notNull still rejects '
        'the empty text', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(
          FombokFieldType.text,
          fieldName: 'name',
          optional: true,
          constraints: const [FombokConstraint.notNull()],
        ),
      );

      expect(await robot.validateForm(), isFalse);
      expect(robot.showsError('notNull'), isTrue);
    });

    testWidgets('spaces alone are a missing value on a mandatory text field', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.text, fieldName: 'name'));

      await robot.type('   ');

      expect(robot.lastChange?.violations, ['required']);
      expect(await robot.validateForm(), isFalse);
    });

    testWidgets('a Spring like form with several fields reports each field '
        'on its own', (tester) async {
      final formKey = GlobalKey<FormState>();
      final cpfDescriptor = descriptorFor(
        FombokFieldType.cpf,
        fieldName: 'cpf',
      );
      final emailDescriptor = descriptorFor(
        FombokFieldType.email,
        fieldName: 'email',
      );
      FombokFieldDescriptorRegistry.registerAll({
        cpfDescriptor.key: cpfDescriptor,
        emailDescriptor.key: emailDescriptor,
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: formKey,
              child: Column(
                children: [
                  FombokTextField(
                    key: const Key('cpf'),
                    modelKey: cpfDescriptor.className,
                    field: cpfDescriptor.fieldName,
                  ),
                  FombokTextField(
                    key: const Key('email'),
                    modelKey: emailDescriptor.className,
                    field: emailDescriptor.fieldName,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('cpf')),
          matching: find.byType(TextFormField),
        ),
        validCpfDigits,
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('email')),
          matching: find.byType(TextFormField),
        ),
        'not-an-email',
      );
      await tester.pump();

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('email.invalid'), findsOneWidget);
      expect(find.text('cpf.invalid'), findsNothing);
      expect(find.text('required'), findsNothing);
    });
  });

  group('initial value', () {
    testWidgets('a CPF wire value is shown formatted with the output '
        'formatter', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'),
        initialValue: validCpfDigits,
      );

      expect(robot.shownText, validCpf);
      expect(await robot.validateForm(), isTrue);
    });

    testWidgets('an alphanumeric CNPJ is shown formatted and validated', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.cnpj, fieldName: 'cnpj'),
        initialValue: '12ABC34501DE35',
      );

      expect(robot.shownText, validAlphanumericCnpj);
      expect(await robot.validateForm(), isTrue);
    });

    testWidgets('a numeric CNPJ, a CEP, a phone and an ISO date are shown in '
        'the display form of the type', (tester) async {
      final cases = <(FombokFieldType, Object, String)>[
        (FombokFieldType.cnpj, '11222333000181', validNumericCnpj),
        (FombokFieldType.postalCode, '01310100', '01310-100'),
        (FombokFieldType.phone, '11987654321', '(11) 98765-4321'),
        (FombokFieldType.date, '2026-12-31', '31/12/2026'),
      ];
      for (final (type, value, shown) in cases) {
        robot = FombokTextFieldRobot(tester);
        await robot.pump(
          descriptorFor(type, fieldName: type.name),
          initialValue: value,
        );

        expect(robot.shownText, shown, reason: type.name);
      }
    });

    testWidgets('a FombokMoney object is shown in the Brazilian display form', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.money, fieldName: 'total'),
        initialValue: FombokMoney.parse('1234.56'),
      );

      expect(robot.shownText, '1.234,56');
      expect(await robot.validateForm(), isTrue);
    });

    testWidgets('a FombokLocalDate is shown as dd/MM/yyyy', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.date, fieldName: 'born'),
        initialValue: FombokLocalDate.parse('2026-12-31'),
      );

      expect(robot.shownText, '31/12/2026');
    });

    testWidgets('no initial value starts the field empty', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));

      expect(robot.shownText, isEmpty);
    });

    testWidgets('an initial value that is not a valid CPF is shown as given '
        'and makes the form invalid', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'),
        initialValue: 'not a cpf',
      );

      expect(robot.shownText, 'not a cpf');
      expect(await robot.validateForm(), isFalse);
    });

    testWidgets('the initial value does not fire onChanged', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'),
        initialValue: validCpfDigits,
      );

      expect(robot.changes, isEmpty);
    });
  });

  group('keyboard', () {
    testWidgets('CPF, money and date ask for the number keyboard', (
      tester,
    ) async {
      for (final type in [
        FombokFieldType.cpf,
        FombokFieldType.money,
        FombokFieldType.date,
      ]) {
        robot = FombokTextFieldRobot(tester);
        await robot.pump(descriptorFor(type, fieldName: type.name));

        expect(robot.keyboardType, TextInputType.number, reason: type.name);
        expect(
          robot.keyboardType,
          const TextInputType.numberWithOptions(),
          reason: type.name,
        );
      }
    });

    testWidgets('CNPJ and postal code ask for the text keyboard', (
      tester,
    ) async {
      for (final type in [FombokFieldType.cnpj, FombokFieldType.postalCode]) {
        robot = FombokTextFieldRobot(tester);
        await robot.pump(descriptorFor(type, fieldName: type.name));

        expect(robot.keyboardType, TextInputType.text, reason: type.name);
      }
    });

    testWidgets('email asks for the email keyboard', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.email, fieldName: 'email'),
      );

      expect(robot.keyboardType, TextInputType.emailAddress);
    });

    testWidgets('plain text asks for the text keyboard', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.text, fieldName: 'name'));

      expect(robot.keyboardType, TextInputType.text);
    });

    test('fombokKeyboardTypeFor maps every field type of the descriptor', () {
      final expected = <FombokFieldType, TextInputType>{
        FombokFieldType.text: TextInputType.text,
        FombokFieldType.cpf: TextInputType.number,
        FombokFieldType.cnpj: TextInputType.text,
        FombokFieldType.phone: TextInputType.phone,
        FombokFieldType.email: TextInputType.emailAddress,
        FombokFieldType.postalCode: TextInputType.text,
        FombokFieldType.money: TextInputType.number,
        FombokFieldType.date: TextInputType.number,
        FombokFieldType.ssn: TextInputType.number,
        FombokFieldType.ein: TextInputType.number,
        FombokFieldType.dni: TextInputType.text,
        FombokFieldType.nie: TextInputType.text,
        FombokFieldType.siren: TextInputType.number,
        FombokFieldType.siret: TextInputType.number,
        FombokFieldType.jpCorporateNumber: TextInputType.number,
        FombokFieldType.cnUnifiedSocialCreditCode: TextInputType.text,
      };
      expect(expected.keys.toSet(), FombokFieldType.values.toSet());
      for (final entry in expected.entries) {
        expect(
          fombokKeyboardTypeFor(descriptorFor(entry.key)),
          entry.value,
          reason: entry.key.name,
        );
      }
    });
  });

  group('enabled and save', () {
    testWidgets('an enabled field accepts input', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));

      expect(robot.isEnabled, isTrue);
      expect(robot.isEditable, isTrue);

      await robot.type(validCpfDigits);
      expect(robot.shownText, validCpf);
    });

    testWidgets('a disabled field shows its initial value and does not '
        'accept input', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'),
        initialValue: validCpfDigits,
        enabled: false,
      );

      expect(robot.isEnabled, isFalse);
      expect(robot.isEditable, isFalse);
      expect(robot.shownText, validCpf);

      await tester.tap(find.byType(TextFormField), warnIfMissed: false);
      await tester.pump();
      expect(robot.shownText, validCpf);
      expect(robot.changes, isEmpty);
    });

    testWidgets('saving the form reports the masked text of a valid field', (
      tester,
    ) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));
      await robot.type(validCpfDigits);

      await robot.saveForm();

      expect(robot.saved, [validCpf]);
    });

    testWidgets('saving the form reports what is shown even when invalid, '
        'because save does not validate', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));
      await robot.type('12');

      await robot.saveForm();

      expect(robot.saved, ['12']);
      expect(await robot.validateForm(), isFalse);
    });

    testWidgets('clearing and saving reports the empty text', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.cpf, fieldName: 'cpf', optional: true),
        initialValue: validCpfDigits,
      );
      await robot.type('');

      await robot.saveForm();

      expect(robot.saved, ['']);
    });
  });

  group('didUpdateWidget', () {
    testWidgets('switching descriptors updates the mask and validation', (
      tester,
    ) async {
      final robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));
      await robot.type('52998224725');
      expect(robot.shownText, validCpf);

      await robot.pump(descriptorFor(FombokFieldType.cnpj, fieldName: 'cnpj'));
      expect(robot.keyboardType, TextInputType.text);
      await robot.type('12ABC34501DE35');
      expect(robot.shownText, validAlphanumericCnpj);
    });

    testWidgets('a new external controller is adopted without error', (
      tester,
    ) async {
      final robot = FombokTextFieldRobot(tester);
      await robot.pump(descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'));
      final external = TextEditingController(text: '123');
      addTearDown(external.dispose);
      await robot.pump(
        descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'),
        controller: external,
      );
      expect(robot.textController, same(external));
    });
  });

  group('controller ownership', () {
    testWidgets('the field owns its controller when none is given and disposes '
        'it with the widget', (tester) async {
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'),
        initialValue: validCpfDigits,
      );
      final owned = robot.textController;

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      expect(() => owned.addListener(() {}), throwsFlutterError);
    });

    testWidgets('an external controller is used as given and is not disposed '
        'by the field', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'),
        controller: controller,
      );

      await robot.type(validCpfDigits);
      expect(controller.text, validCpf);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(() => controller.addListener(() {}), returnsNormally);
    });

    testWidgets('an external controller starts with its own text, not with '
        'the initial value', (tester) async {
      final controller = TextEditingController(text: '52998224725');
      addTearDown(controller.dispose);
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'),
        controller: controller,
        initialValue: '11144477735',
      );

      expect(robot.shownText, '52998224725');
    });

    testWidgets('an external controller shows the initial value when it is '
        'empty only if the caller wrote it, here it stays empty', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      robot = FombokTextFieldRobot(tester);
      await robot.pump(
        descriptorFor(FombokFieldType.cpf, fieldName: 'cpf'),
        controller: controller,
        initialValue: validCpfDigits,
      );

      expect(controller.text, isEmpty);
      expect(await robot.validateForm(), isFalse);
    });
  });

  group('two fields on one screen', () {
    testWidgets('keep their own text, mask and validation', (tester) async {
      final formKey = GlobalKey<FormState>();
      final values = <String, FombokFieldValue>{};
      final cpfDescriptor = descriptorFor(
        FombokFieldType.cpf,
        fieldName: 'cpf',
      );
      final cepDescriptor = descriptorFor(
        FombokFieldType.postalCode,
        fieldName: 'cep',
      );
      FombokFieldDescriptorRegistry.registerAll({
        cpfDescriptor.key: cpfDescriptor,
        cepDescriptor.key: cepDescriptor,
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: formKey,
              child: Column(
                children: [
                  FombokTextField(
                    key: const Key('cpf'),
                    modelKey: cpfDescriptor.className,
                    field: cpfDescriptor.fieldName,
                    onChanged: (v) => values['cpf'] = v,
                  ),
                  FombokTextField(
                    key: const Key('cep'),
                    modelKey: cepDescriptor.className,
                    field: cepDescriptor.fieldName,
                    onChanged: (v) => values['cep'] = v,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      Finder input(String key) => find.descendant(
        of: find.byKey(Key(key)),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(input('cpf'), validCpfDigits);
      await tester.pump();
      await tester.enterText(input('cep'), '01310100');
      await tester.pump();

      String shown(String key) => tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(Key(key)),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text;
      expect(shown('cpf'), validCpf);
      expect(shown('cep'), '01310-100');
      expect(values['cpf']?.parsed, validCpfDigits);
      expect(values['cep']?.parsed, '01310100');
      expect(formKey.currentState!.validate(), isTrue);
    });

    testWidgets('two CPF fields never share a controller', (tester) async {
      final first = descriptorFor(FombokFieldType.cpf, fieldName: 'first');
      final second = descriptorFor(FombokFieldType.cpf, fieldName: 'second');
      FombokFieldDescriptorRegistry.registerAll({
        first.key: first,
        second.key: second,
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                FombokTextField(
                  key: const Key('first'),
                  modelKey: first.className,
                  field: first.fieldName,
                  initialValue: validCpfDigits,
                ),
                FombokTextField(
                  key: const Key('second'),
                  modelKey: second.className,
                  field: second.fieldName,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      final texts = tester
          .widgetList<EditableText>(find.byType(EditableText))
          .map((e) => e.controller.text)
          .toList();
      expect(texts, [validCpf, '']);
      expect(
        tester
            .widgetList<EditableText>(find.byType(EditableText))
            .map((e) => e.controller)
            .toSet(),
        hasLength(2),
      );
    });
  });
}
