/// Robot pattern of the Fombok input widget (decision 0035), so every widget
/// test reads as a behaviour: give a descriptor, type, submit, expect.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/ui.dart';

/// Builds a [FombokFieldDescriptor] on the same type rules the generated
/// descriptor of an annotated model field uses, so the widget is tested
/// against the descriptor contract and not against a hand written mask.
FombokFieldDescriptor descriptorFor(
  FombokFieldType type, {
  String fieldName = 'value',
  String className = 'Order',
  bool optional = false,
  String? message,
  String? label,
  List<FombokConstraint> constraints = const [],
}) {
  final (inputFormatter, parser, outputFormatter, validator) = switch (type) {
    FombokFieldType.cpf => (
      FombokCpfRule.formatInput,
      FombokCpfRule.parse,
      FombokCpfRule.formatOutput,
      FombokCpfRule.validate,
    ),
    FombokFieldType.cnpj => (
      FombokCnpjRule.formatInput,
      FombokCnpjRule.parse,
      FombokCnpjRule.formatOutput,
      FombokCnpjRule.validate,
    ),
    FombokFieldType.phone => (
      FombokPhoneRule.formatInput,
      FombokPhoneRule.parse,
      FombokPhoneRule.formatOutput,
      FombokPhoneRule.validate,
    ),
    FombokFieldType.email => (
      FombokEmailRule.formatInput,
      FombokEmailRule.parse,
      FombokEmailRule.formatOutput,
      FombokEmailRule.validate,
    ),
    FombokFieldType.postalCode => (
      FombokPostalCodeRule.formatInput,
      FombokPostalCodeRule.parse,
      FombokPostalCodeRule.formatOutput,
      FombokPostalCodeRule.validate,
    ),
    FombokFieldType.money => (
      FombokMoneyRule.formatInput,
      FombokMoneyRule.parse,
      FombokMoneyRule.formatOutput,
      FombokMoneyRule.validate,
    ),
    FombokFieldType.date => (
      FombokDateRule.formatInput,
      FombokDateRule.parse,
      FombokDateRule.formatOutput,
      FombokDateRule.validate,
    ),
    FombokFieldType.ssn => (
      FombokSsnRule.formatInput,
      FombokSsnRule.parse,
      FombokSsnRule.formatOutput,
      FombokSsnRule.validate,
    ),
    FombokFieldType.ein => (
      FombokEinRule.formatInput,
      FombokEinRule.parse,
      FombokEinRule.formatOutput,
      FombokEinRule.validate,
    ),
    FombokFieldType.dni => (
      FombokDniRule.formatInput,
      FombokDniRule.parse,
      FombokDniRule.formatOutput,
      FombokDniRule.validate,
    ),
    FombokFieldType.nie => (
      FombokNieRule.formatInput,
      FombokNieRule.parse,
      FombokNieRule.formatOutput,
      FombokNieRule.validate,
    ),
    FombokFieldType.siren => (
      FombokSirenRule.formatInput,
      FombokSirenRule.parse,
      FombokSirenRule.formatOutput,
      FombokSirenRule.validate,
    ),
    FombokFieldType.siret => (
      FombokSiretRule.formatInput,
      FombokSiretRule.parse,
      FombokSiretRule.formatOutput,
      FombokSiretRule.validate,
    ),
    FombokFieldType.jpCorporateNumber => (
      FombokJpCorporateNumberRule.formatInput,
      FombokJpCorporateNumberRule.parse,
      FombokJpCorporateNumberRule.formatOutput,
      FombokJpCorporateNumberRule.validate,
    ),
    FombokFieldType.cnUnifiedSocialCreditCode => (
      FombokCnUnifiedSocialCreditCodeRule.formatInput,
      FombokCnUnifiedSocialCreditCodeRule.parse,
      FombokCnUnifiedSocialCreditCodeRule.formatOutput,
      FombokCnUnifiedSocialCreditCodeRule.validate,
    ),
    FombokFieldType.text => (
      FombokTextRule.formatInput,
      FombokTextRule.parse,
      FombokTextRule.formatOutput,
      FombokTextRule.validate,
    ),
  };
  return FombokFieldDescriptor(
    className: className,
    fieldName: fieldName,
    type: type,
    optional: optional,
    inputFormatter: inputFormatter,
    parser: parser,
    outputFormatter: outputFormatter,
    validator: validator,
    constraints: constraints,
    message: message,
    locale: label,
  );
}

/// A descriptor for a Brazilian phone field, as the generator emits it for
/// `@Phone String phone`.
FombokFieldDescriptor phoneDescriptor({bool optional = false}) => descriptorFor(
  FombokFieldType.phone,
  fieldName: 'phone',
  optional: optional,
);

/// A descriptor for a money field, as the generator emits it for
/// `@Money FombokMoney total`.
FombokFieldDescriptor moneyDescriptor({bool optional = false}) => descriptorFor(
  FombokFieldType.money,
  fieldName: 'total',
  optional: optional,
);

/// Robot of a screen with one [FombokTextField] inside a [Form].
class FombokTextFieldRobot {
  FombokTextFieldRobot(this.tester);

  final WidgetTester tester;

  /// Key of the input, the single source used by every finder of this robot.
  static const Key fieldKey = Key('fombok-text-field');

  /// Key of the submit button of the host screen.
  static const Key submitKey = Key('fombok-submit');

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  /// Every value reported through `onChanged`, in order.
  final List<FombokFieldValue> changes = [];

  /// Every text reported through `onSaved`, in order.
  final List<String?> saved = [];

  /// The last value reported through `onChanged`, or null when none was.
  FombokFieldValue? get lastChange => changes.isEmpty ? null : changes.last;

  /// Pumps a Material application hosting one field inside a form.
  Future<void> pump(
    FombokFieldDescriptor descriptor, {
    Object? initialValue,
    bool enabled = true,
    FombokValidateKey validateKey = FombokValidateKey.submit,
    FombokTypeError typeError = FombokTypeError.invalid,
    String? placeholder,
    TextEditingController? controller,
  }) async {
    FombokFieldDescriptorRegistry.register(descriptor);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: formKey,
            child: Column(
              children: [
                FombokTextField(
                  key: fieldKey,
                  modelKey: descriptor.className,
                  field: descriptor.fieldName,
                  controller: controller,
                  initialValue: initialValue,
                  enabled: enabled,
                  validateKey: validateKey,
                  typeError: typeError,
                  placeholder: placeholder,
                  onChanged: changes.add,
                  onSaved: saved.add,
                ),
                TextButton(
                  key: submitKey,
                  onPressed: () => formKey.currentState!.save(),
                  child: const Text('Save'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Finder get _field => find.byKey(fieldKey);
  Finder get _editable =>
      find.descendant(of: _field, matching: find.byType(EditableText));
  Finder get _textFormField =>
      find.descendant(of: _field, matching: find.byType(TextFormField));

  /// Types [text] as the keyboard would and lets the field rebuild.
  Future<void> type(String text) async {
    await tester.enterText(_textFormField, text);
    await tester.pump();
  }

  /// The text the user sees in the field.
  String get shownText =>
      tester.widget<EditableText>(_editable).controller.text;

  /// The value held by the text editing controller.
  TextEditingController get textController =>
      tester.widget<EditableText>(_editable).controller;

  /// The keyboard configuration the field asked for.
  TextInputType? get keyboardType =>
      tester.widget<EditableText>(_editable).keyboardType;

  Finder get _textField =>
      find.descendant(of: _field, matching: find.byType(TextField));

  /// Whether the field accepts input.
  bool get isEnabled => tester.widget<TextField>(_textField).enabled ?? true;

  /// Whether the user can edit, that is enabled and not read only.
  bool get isEditable {
    final textField = tester.widget<TextField>(_textField);
    final editable = tester.widget<EditableText>(_editable);
    return (textField.enabled ?? true) && !editable.readOnly;
  }

  /// The decoration of the underlying text field.
  InputDecoration? get decoration =>
      tester.widget<TextField>(_textField).decoration;

  /// The hint shown in the empty field.
  String? get hintText {
    final hint = decoration?.hint;
    if (hint is ExcludeSemantics && hint.child is Text) {
      return (hint.child! as Text).data;
    }
    return decoration?.hintText;
  }

  /// Runs the validators of the form and lets the error text rebuild.
  Future<bool> validateForm() async {
    final result = formKey.currentState!.validate();
    await tester.pump();
    return result;
  }

  /// Saves the form through the submit button of the host screen.
  Future<void> saveForm() async {
    await tester.tap(find.byKey(submitKey));
    await tester.pump();
  }

  /// Whether an error text with exactly [text] is on screen.
  bool showsError(String text) => find.text(text).evaluate().length == 1;

  /// Removes the focus from the field and lets the validation run.
  Future<void> blur() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
  }
}
