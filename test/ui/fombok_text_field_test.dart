import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/fombok_generated/fombok_registry.dart';
import 'package:fombok/ui.dart';

FombokFieldDescriptor _cpfDescriptor({
  String className = 'Order',
  String fieldName = 'cpf',
  bool optional = false,
  String? message,
  List<FombokConstraint> constraints = const [],
}) {
  return FombokFieldDescriptor(
    className: className,
    fieldName: fieldName,
    type: FombokFieldType.cpf,
    optional: optional,
    inputFormatter: FombokCpfRule.formatInput,
    parser: FombokCpfRule.parse,
    outputFormatter: FombokCpfRule.formatOutput,
    validator: FombokCpfRule.validate,
    message: message,
    constraints: constraints,
  );
}

Widget _app(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

FombokTextField _field(
  FombokFieldDescriptor descriptor, {
  Key? key,
  Object? initialValue,
  FombokValidateKey validateKey = FombokValidateKey.submit,
  FombokTypeError typeError = FombokTypeError.invalid,
  String? placeholder,
  ValueChanged<FombokFieldValue>? onChanged,
}) {
  FombokFieldDescriptorRegistry.register(descriptor);
  return FombokTextField(
    key: key,
    modelKey: descriptor.className,
    field: descriptor.fieldName,
    initialValue: initialValue,
    validateKey: validateKey,
    typeError: typeError,
    placeholder: placeholder,
    onChanged: onChanged,
  );
}

void main() {
  group('FombokTextField', () {
    testWidgets('applies the mask of the descriptor while typing', (
      tester,
    ) async {
      FombokFieldValue? last;
      await tester.pumpWidget(
        _app(_field(_cpfDescriptor(), onChanged: (value) => last = value)),
      );

      await tester.enterText(find.byType(TextFormField), '12345678909');
      await tester.pump();

      expect(find.text('123.456.789-09'), findsOneWidget);
      expect(last?.text, '123.456.789-09');
    });

    testWidgets(
      'reports the parsed wire value and no violation on a valid CPF',
      (tester) async {
        FombokFieldValue? last;
        await tester.pumpWidget(
          _app(_field(_cpfDescriptor(), onChanged: (value) => last = value)),
        );

        await tester.enterText(find.byType(TextFormField), '123.456.789-09');
        await tester.pump();

        expect(last?.parsed, '12345678909');
        expect(last?.violations, isEmpty);
        expect(last?.isValid, isTrue);
      },
    );

    testWidgets('reports the type rule violation of an invalid CPF', (
      tester,
    ) async {
      FombokFieldValue? last;
      await tester.pumpWidget(
        _app(_field(_cpfDescriptor(), onChanged: (value) => last = value)),
      );

      await tester.enterText(find.byType(TextFormField), '11111111111');
      await tester.pump();

      expect(last?.parsed, '11111111111');
      expect(last?.violations, contains('cpf.invalid'));
      expect(last?.isValid, isFalse);
    });

    testWidgets('validateKey typing shows the violation code while typing', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(
        _app(
          Form(
            key: formKey,
            child: _field(
              _cpfDescriptor(),
              validateKey: FombokValidateKey.typing,
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), '123');
      await tester.pump();

      expect(find.text('cpf.format'), findsOneWidget);
      expect(formKey.currentState?.validate(), isFalse);
    });

    testWidgets('validateKey submit is the default and shows no error while '
        'typing', (tester) async {
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(
        _app(Form(key: formKey, child: _field(_cpfDescriptor()))),
      );

      await tester.enterText(find.byType(TextFormField), '123');
      await tester.pump();
      expect(find.text('cpf.format'), findsNothing);
      expect(formKey.currentState?.validate(), isFalse);
      await tester.pump();
      expect(find.text('cpf.format'), findsOneWidget);
    });

    testWidgets('validateKey blur shows the error only after the field loses '
        'focus', (tester) async {
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(
        _app(
          Form(
            key: formKey,
            child: _field(
              _cpfDescriptor(),
              validateKey: FombokValidateKey.blur,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(TextFormField));
      await tester.pump();
      await tester.enterText(find.byType(TextFormField), '123');
      await tester.pump();
      expect(find.text('cpf.format'), findsNothing);

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(find.text('cpf.format'), findsOneWidget);
    });

    testWidgets('typeError required reports only the missing value', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      final descriptor = _cpfDescriptor(
        className: 'TypeErrorRequired',
        constraints: const [FombokConstraint.notNull(message: 'Informe o CPF')],
      );
      await tester.pumpWidget(
        _app(
          Form(
            key: formKey,
            child: _field(descriptor, typeError: FombokTypeError.required),
          ),
        ),
      );

      expect(formKey.currentState?.validate(), isFalse);
      await tester.pump();
      expect(find.text('Informe o CPF'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '123');
      await tester.pump();
      expect(formKey.currentState?.validate(), isTrue);
    });

    testWidgets('typeError invalid is the default and reports every rule', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      final descriptor = _cpfDescriptor(
        className: 'TypeErrorInvalid',
        message: 'CPF inválido',
        constraints: const [FombokConstraint.notNull(message: 'Informe o CPF')],
      );
      await tester.pumpWidget(
        _app(Form(key: formKey, child: _field(descriptor))),
      );

      expect(formKey.currentState?.validate(), isFalse);
      await tester.pump();
      expect(find.text('Informe o CPF'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '123');
      await tester.pump();
      expect(formKey.currentState?.validate(), isFalse);
      await tester.pump();
      expect(find.text('CPF inválido'), findsOneWidget);
    });

    testWidgets('typeError server defers the validation to the server', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      final descriptor = _cpfDescriptor(className: 'TypeErrorServer');
      await tester.pumpWidget(
        _app(
          Form(
            key: formKey,
            child: _field(descriptor, typeError: FombokTypeError.server),
          ),
        ),
      );

      expect(formKey.currentState?.validate(), isTrue);
      await tester.enterText(find.byType(TextFormField), 'invalid');
      await tester.pump();
      expect(find.text('cpf.invalid'), findsNothing);
      expect(formKey.currentState?.validate(), isTrue);
    });

    testWidgets('a missing descriptor throws a readable error naming model '
        'and field', (tester) async {
      await tester.pumpWidget(
        _app(
          const FombokTextField(
            modelKey: 'UnregisteredModel',
            field: 'missingField',
          ),
        ),
      );
      final error = tester.takeException();
      expect(error, isA<FombokFieldDescriptorNotFoundException>());
      final message = error.toString();
      expect(message, contains('UnregisteredModel'));
      expect(message, contains('missingField'));
      expect(message, contains('fombokRegisterFieldDescriptors'));
    });

    testWidgets('resolves the generated descriptor of Order.cpf through the '
        'modelKey and field', (tester) async {
      fombokRegisterFieldDescriptors();
      await tester.pumpWidget(
        _app(
          const FombokTextField(
            modelKey: 'Order',
            field: 'cpf',
            initialValue: '52998224725',
          ),
        ),
      );

      expect(find.text('529.982.247-25'), findsOneWidget);
    });

    String? hintTextOf(WidgetTester tester) {
      final textField = tester.widget<TextField>(find.byType(TextField));
      final hint = textField.decoration?.hint;
      if (hint is ExcludeSemantics && hint.child is Text) {
        return (hint.child! as Text).data;
      }
      return textField.decoration?.hintText;
    }

    testWidgets('uses the type default placeholder as an excluded hint '
        'widget', (tester) async {
      await tester.pumpWidget(_app(_field(_cpfDescriptor())));

      expect(hintTextOf(tester), '000.000.000-00');
    });

    testWidgets('the placeholder parameter overrides the descriptor default', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(_field(_cpfDescriptor(), placeholder: 'CPF do titular')),
      );

      expect(hintTextOf(tester), 'CPF do titular');
    });

    testWidgets('a required field fails validation while empty', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(
        _app(Form(key: formKey, child: _field(_cpfDescriptor()))),
      );

      expect(formKey.currentState?.validate(), isFalse);
    });

    testWidgets('an optional field accepts the empty text', (tester) async {
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(
        _app(Form(key: formKey, child: _field(_cpfDescriptor(optional: true)))),
      );

      expect(formKey.currentState?.validate(), isTrue);
    });

    testWidgets('the initial value is shown formatted with the descriptor', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(_field(_cpfDescriptor(), initialValue: '12345678909')),
      );

      expect(find.text('123.456.789-09'), findsOneWidget);
    });

    testWidgets('a money field gets the number keyboard of its type', (
      tester,
    ) async {
      final money = FombokFieldDescriptor(
        className: 'MoneyOrder',
        fieldName: 'total',
        type: FombokFieldType.money,
        optional: true,
        inputFormatter: FombokMoneyRule.formatInput,
        parser: FombokMoneyRule.parse,
        outputFormatter: FombokMoneyRule.formatOutput,
        validator: FombokMoneyRule.validate,
      );

      expect(fombokKeyboardTypeFor(money), TextInputType.number);

      await tester.pumpWidget(_app(_field(money)));
      expect(find.byType(TextFormField), findsOneWidget);
    });
  });

    testWidgets('the hint is excluded from semantics and a wrapping label '
        'names the input', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          Semantics(
            label: 'CPF',
            child: _field(_cpfDescriptor()),
          ),
        ),
      );
      final editable = find.descendant(
        of: find.byType(TextField),
        matching: find.byType(EditableText),
      );
      final empty = tester.getSemantics(editable);
      expect(empty.label, 'CPF');
      expect(empty.flagsCollection.isTextField, isTrue);
      expect(find.bySemanticsLabel('000.000.000-00'), findsNothing);

      await tester.enterText(find.byType(TextFormField), '52998224725');
      await tester.pump();
      final filled = tester.getSemantics(editable);
      expect(filled.label, 'CPF');
      expect(filled.value, '529.982.247-25');
      handle.dispose();
    });
}
