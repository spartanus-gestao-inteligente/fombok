/// The text field that consumes the generated field descriptor of decision
/// 0035: the mask, the parser and the validation of a model field are read
/// from the descriptor, so the developer writes one annotation on the model
/// and the input already knows the mask.
///
/// Validation here mirrors the rules of the type and the constraints of the
/// model; the back end and the database remain the source of truth.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fombok/src/field/fombok_field_descriptor.dart';

/// The value of a [FombokTextField] after an edit.
class FombokFieldValue {
  const FombokFieldValue({
    required this.text,
    required this.parsed,
    required this.violations,
  });

  /// The masked text shown in the field.
  final String text;

  /// The canonical wire value, or null while the text is not parseable yet.
  final String? parsed;

  /// Violation codes of the type rule and of the constraints. Empty means
  /// valid.
  final List<String> violations;

  /// Whether the text passes the type rule and the constraints.
  bool get isValid => violations.isEmpty;
}

/// Formats the text as the user types with the mask of the descriptor.
class FombokFieldInputFormatter extends TextInputFormatter {
  const FombokFieldInputFormatter(this.descriptor);

  final FombokFieldDescriptor descriptor;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final masked = descriptor.formatInput(newValue.text);
    if (masked == newValue.text) {
      return newValue;
    }
    return TextEditingValue(
      text: masked,
      selection: TextSelection.collapsed(offset: masked.length),
    );
  }
}

/// The keyboard suited to the type of [descriptor].
TextInputType fombokKeyboardTypeFor(FombokFieldDescriptor descriptor) {
  return switch (descriptor.type) {
    FombokFieldType.email => TextInputType.emailAddress,
    FombokFieldType.phone => TextInputType.phone,
    FombokFieldType.money ||
    FombokFieldType.cpf ||
    FombokFieldType.cnpj ||
    FombokFieldType.postalCode ||
    FombokFieldType.date => TextInputType.number,
    FombokFieldType.text => TextInputType.text,
  };
}

/// A text field bound to one generated field descriptor (decision 0035).
///
/// The mask, the parser, the output formatter and the validation come from
/// [descriptor], so a field annotated as CPF cannot silently become a plain
/// text input. Pass [initialValue] to show an existing value already
/// formatted, and read the parsed value and the violations in [onChanged].
class FombokTextField extends StatefulWidget {
  const FombokTextField({
    super.key,
    required this.descriptor,
    this.controller,
    this.initialValue,
    this.labelText,
    this.enabled = true,
    this.autovalidateMode = AutovalidateMode.disabled,
    this.onChanged,
    this.onSaved,
  });

  /// The generated descriptor of the model field this input edits.
  final FombokFieldDescriptor descriptor;

  /// External controller. When omitted the field owns its controller.
  final TextEditingController? controller;

  /// Existing value shown formatted with the output formatter of the type.
  final Object? initialValue;

  /// Label of the decoration, when any.
  final String? labelText;

  final bool enabled;
  final AutovalidateMode autovalidateMode;

  /// Called on every edit with the masked text, the parsed value and the
  /// violations of the current text.
  final ValueChanged<FombokFieldValue>? onChanged;

  /// Called by the enclosing form on save with the masked text.
  final FormFieldSetter<String>? onSaved;

  @override
  State<FombokTextField> createState() => _FombokTextFieldState();
}

class _FombokTextFieldState extends State<FombokTextField> {
  late final TextEditingController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        TextEditingController(
          text: widget.initialValue == null
              ? ''
              : widget.descriptor.format(widget.initialValue),
        );
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  List<String> _violationsOf(String raw) {
    final parsed = widget.descriptor.parse(raw);
    return widget.descriptor.validate(parsed ?? raw);
  }

  String? _validate(String? raw) {
    final violations = _violationsOf(raw ?? '');
    if (violations.isEmpty) {
      return null;
    }
    return widget.descriptor.message ?? violations.first;
  }

  void _handleChanged(String raw) {
    final onChanged = widget.onChanged;
    if (onChanged == null) {
      return;
    }
    onChanged(
      FombokFieldValue(
        text: raw,
        parsed: widget.descriptor.parse(raw),
        violations: _violationsOf(raw),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      enabled: widget.enabled,
      keyboardType: fombokKeyboardTypeFor(widget.descriptor),
      inputFormatters: [FombokFieldInputFormatter(widget.descriptor)],
      autovalidateMode: widget.autovalidateMode,
      validator: _validate,
      onChanged: _handleChanged,
      onSaved: widget.onSaved,
      decoration: InputDecoration(labelText: widget.labelText),
    );
  }
}
