import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/ui.dart';
import 'package:material_ui/material_ui.dart';

FombokFieldDescriptor _descriptor({
  required String className,
  required String fieldName,
  bool messageBack = false,
  bool messageBackAll = false,
  String? message,
}) {
  return FombokFieldDescriptor(
    className: className,
    fieldName: fieldName,
    type: FombokFieldType.cpf,
    optional: false,
    inputFormatter: FombokCpfRule.formatInput,
    parser: FombokCpfRule.parse,
    outputFormatter: FombokCpfRule.formatOutput,
    validator: FombokCpfRule.validate,
    message: message,
    messageBack: messageBack,
    messageBackAll: messageBackAll,
  );
}

Widget _app(FombokTextField field) => MaterialApp(
  home: Scaffold(body: Form(child: field)),
);

void main() {
  setUp(FombokServerErrors.clear);
  tearDown(FombokServerErrors.clear);

  group('FombokTextField and the server error channel (0068)', () {
    testWidgets('a messageBack field shows the back-end message and clears it '
        'on edit', (tester) async {
      final descriptor = _descriptor(
        className: 'ServerEmail',
        fieldName: 'email',
        messageBack: true,
        message: 'local message',
      );
      FombokFieldDescriptorRegistry.register(descriptor);
      await tester.pumpWidget(
        _app(const FombokTextField(modelKey: 'ServerEmail', field: 'email')),
      );

      FombokServerErrors.setFrom('ServerEmail', const {
        'email': 'must be unique',
      });
      await tester.pump();
      expect(find.text('must be unique'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '52998224725');
      await tester.pump();
      expect(find.text('must be unique'), findsNothing);
      expect(FombokServerErrors.hasMessage('ServerEmail', 'email'), isFalse);
    });

    testWidgets('a MessageBack field shows unknown back-end messages', (
      tester,
    ) async {
      final descriptor = _descriptor(
        className: 'ServerCpf',
        fieldName: 'cpf',
        messageBackAll: true,
      );
      FombokFieldDescriptorRegistry.register(descriptor);
      await tester.pumpWidget(
        _app(const FombokTextField(modelKey: 'ServerCpf', field: 'cpf')),
      );

      FombokServerErrors.setFrom('ServerCpf', const {
        'cpf': 'custom rule from the back end',
      });
      await tester.pump();
      expect(find.text('custom rule from the back end'), findsOneWidget);
    });

    testWidgets('a field without messageBack or MessageBack ignores the '
        'channel', (tester) async {
      final descriptor = _descriptor(
        className: 'ServerPlain',
        fieldName: 'cpf',
        message: 'local message',
      );
      FombokFieldDescriptorRegistry.register(descriptor);
      await tester.pumpWidget(
        _app(const FombokTextField(modelKey: 'ServerPlain', field: 'cpf')),
      );

      FombokServerErrors.setFrom('ServerPlain', const {
        'cpf': 'must be unique',
      });
      await tester.pump();
      expect(find.text('must be unique'), findsNothing);
    });

    testWidgets('editing the field clears the message of that field only', (
      tester,
    ) async {
      final first = _descriptor(
        className: 'ServerTwo',
        fieldName: 'cpf',
        messageBack: true,
      );
      final second = FombokFieldDescriptor(
        className: 'ServerTwo',
        fieldName: 'email',
        type: FombokFieldType.email,
        optional: false,
        inputFormatter: FombokEmailRule.formatInput,
        parser: FombokEmailRule.parse,
        outputFormatter: FombokEmailRule.formatOutput,
        validator: FombokEmailRule.validate,
        messageBack: true,
      );
      FombokFieldDescriptorRegistry.register(first);
      FombokFieldDescriptorRegistry.register(second);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              child: Column(
                children: const [
                  FombokTextField(modelKey: 'ServerTwo', field: 'cpf'),
                  FombokTextField(modelKey: 'ServerTwo', field: 'email'),
                ],
              ),
            ),
          ),
        ),
      );

      FombokServerErrors.setFrom('ServerTwo', const {
        'cpf': 'cpf back message',
        'email': 'email back message',
      });
      await tester.pump();
      expect(find.text('cpf back message'), findsOneWidget);
      expect(find.text('email back message'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, '52998224725');
      await tester.pump();
      expect(find.text('cpf back message'), findsNothing);
      expect(find.text('email back message'), findsOneWidget);
    });

    testWidgets('typeError server also shows the server message', (
      tester,
    ) async {
      final descriptor = _descriptor(className: 'ServerType', fieldName: 'cpf');
      FombokFieldDescriptorRegistry.register(descriptor);
      await tester.pumpWidget(
        _app(
          const FombokTextField(
            modelKey: 'ServerType',
            field: 'cpf',
            typeError: FombokTypeError.server,
          ),
        ),
      );

      FombokServerErrors.setFrom('ServerType', const {
        'cpf': 'must be a valid CPF',
      });
      await tester.pump();
      expect(find.text('must be a valid CPF'), findsOneWidget);
    });
  });
}
