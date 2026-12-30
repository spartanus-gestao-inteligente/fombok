import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/field/fombok_field_descriptor.dart';
import 'package:fombok/src/field/fombok_field_rules.dart';
import 'package:fombok/ui.dart';

FombokFieldDescriptor _cpfDescriptor({bool optional = false}) {
  return FombokFieldDescriptor(
    className: 'Order',
    fieldName: 'cpf',
    type: FombokFieldType.cpf,
    optional: optional,
    inputFormatter: FombokCpfRule.formatInput,
    parser: FombokCpfRule.parse,
    outputFormatter: FombokCpfRule.formatOutput,
    validator: FombokCpfRule.validate,
  );
}

Widget _app(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

void main() {
  group('FombokTextField', () {
    testWidgets('applies the mask of the descriptor while typing', (
      tester,
    ) async {
      FombokFieldValue? last;
      await tester.pumpWidget(
        _app(
          FombokTextField(
            descriptor: _cpfDescriptor(),
            labelText: 'CPF',
            onChanged: (value) => last = value,
          ),
        ),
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
          _app(
            FombokTextField(
              descriptor: _cpfDescriptor(),
              onChanged: (value) => last = value,
            ),
          ),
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
        _app(
          FombokTextField(
            descriptor: _cpfDescriptor(),
            onChanged: (value) => last = value,
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), '11111111111');
      await tester.pump();

      expect(last?.parsed, '11111111111');
      expect(last?.violations, contains('cpf.invalid'));
      expect(last?.isValid, isFalse);
    });

    testWidgets('the form validator shows the violation code', (tester) async {
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(
        _app(
          Form(
            key: formKey,
            child: FombokTextField(
              descriptor: _cpfDescriptor(),
              autovalidateMode: AutovalidateMode.onUserInteraction,
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), '123');
      await tester.pump();

      expect(find.text('cpf.format'), findsOneWidget);
      expect(formKey.currentState?.validate(), isFalse);
    });

    testWidgets('a required field fails validation while empty', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(
        _app(
          Form(
            key: formKey,
            child: FombokTextField(descriptor: _cpfDescriptor()),
          ),
        ),
      );

      expect(formKey.currentState?.validate(), isFalse);
    });

    testWidgets('an optional field accepts the empty text', (tester) async {
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(
        _app(
          Form(
            key: formKey,
            child: FombokTextField(descriptor: _cpfDescriptor(optional: true)),
          ),
        ),
      );

      expect(formKey.currentState?.validate(), isTrue);
    });

    testWidgets('the initial value is shown formatted with the descriptor', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          FombokTextField(
            descriptor: _cpfDescriptor(),
            initialValue: '12345678909',
          ),
        ),
      );

      expect(find.text('123.456.789-09'), findsOneWidget);
    });

    testWidgets('a money field gets the number keyboard of its type', (
      tester,
    ) async {
      final money = FombokFieldDescriptor(
        className: 'Order',
        fieldName: 'total',
        type: FombokFieldType.money,
        optional: true,
        inputFormatter: FombokMoneyRule.formatInput,
        parser: FombokMoneyRule.parse,
        outputFormatter: FombokMoneyRule.formatOutput,
        validator: FombokMoneyRule.validate,
      );

      expect(fombokKeyboardTypeFor(money), TextInputType.number);

      await tester.pumpWidget(_app(FombokTextField(descriptor: money)));
      expect(find.byType(TextFormField), findsOneWidget);
    });
  });
}
