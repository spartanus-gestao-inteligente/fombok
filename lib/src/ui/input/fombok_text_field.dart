/// The text field that consumes the generated field descriptor of decisions
/// 0035 and 0067: the mask, the parser and the validation of a model field
/// are read from the generated descriptor map, so the developer writes one
/// annotation on the model and the input already knows the mask.
///
/// The widget takes the model name and the field name (`modelKey` and
/// `field`) and resolves the descriptor from the generated map. `validateKey`
/// chooses when the error fires and `typeError` chooses the error category.
/// When the model annotation opts in (`messageBack: true` or `@MessageBack`,
/// decision 0068), the field also shows the back-end message stored in
/// [FombokServerErrors] for `Model.field` and clears it when the user edits
/// the field. Validation here mirrors the rules of the type and the
/// constraints of the model; the back end and the database remain the source
/// of truth.
library;

import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:fombok/src/date/fombok_chinese_lunar.dart'
    show FombokChineseLunar;
import 'package:fombok/src/date/fombok_calendar_arrow_style.dart';
import 'package:fombok/src/date/fombok_database_type.dart';
import 'package:fombok/src/date/fombok_dates.dart';
import 'package:fombok/src/field/fombok_field_descriptor.dart';
import 'package:fombok/src/field/fombok_field_registry.dart';
import 'package:fombok/src/field/fombok_model_values.dart';
import 'package:fombok/src/locale/phone/fombok_phone_profile.dart';
import 'package:fombok/src/field/fombok_server_errors.dart';

part 'fombok_calendar_symbols.dart';
part 'fombok_graphic_calendar.dart';

/// When the validation error of a [FombokTextField] fires (decision 0067).
enum FombokValidateKey {
  /// Validates on the form submit, the Flutter default.
  submit,

  /// Validates when the field loses focus.
  blur,

  /// Validates as the user types, once the field was edited.
  typing,
}

/// Category of the error a [FombokTextField] reports (decision 0067).
///
/// The message never comes from this enum: it always comes from the field
/// annotation of the model (the binding message or the constraint message).
enum FombokTypeError {
  /// Reports only the missing value error (`@NotNull` or the required rule).
  required,

  /// Reports every local rule: the missing value, the type rule and the
  /// constraints (default).
  invalid,

  /// Defers the validation to the server; the field reports no local error.
  server,
}

/// The value of a [FombokTextField] after an edit.
class FombokFieldValue {
  /// Creates the value snapshot delivered to `onChanged`.
  ///
  /// [text] is the masked text, [parsed] the canonical wire value (null while
  /// the text is incomplete) and [violations] the violation codes of the
  /// current text.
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
///
/// The formatter applies [FombokFieldDescriptor.formatInput] and keeps the
/// cursor after the same number of significant characters it had before the
/// edit, so typing in the middle of the field does not jump the cursor.
class FombokFieldInputFormatter extends TextInputFormatter {
  /// Creates the formatter backed by [descriptor].
  const FombokFieldInputFormatter(this.descriptor);

  /// Descriptor whose input formatter masks the text.
  final FombokFieldDescriptor descriptor;

  static final RegExp _significant = RegExp(r'[0-9A-Za-z]');

  /// Applies the mask of the descriptor to [newValue] and returns the updated
  /// editing value with the cursor placed after the same significant
  /// characters.
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final masked = descriptor.formatInput(newValue.text);
    if (masked == newValue.text) {
      return newValue;
    }
    final rawOffset = newValue.selection.baseOffset;
    final clamped = rawOffset < 0
        ? 0
        : rawOffset > newValue.text.length
        ? newValue.text.length
        : rawOffset;
    var significantLeft = _significant
        .allMatches(newValue.text.substring(0, clamped))
        .length;
    if (descriptor.type == FombokFieldType.phone &&
        descriptor.phoneDdi &&
        !newValue.text.trimLeft().startsWith('+')) {
      // The formatter inserts the country calling code digits as a fixed
      // prefix, so the caret must skip those digits on the first edit
      // (decision 0078).
      significantLeft += fombokPhoneProfileForTag(
        descriptor.resolvedLocaleTag,
      ).countryCode.length;
    }
    var newOffset = masked.length;
    if (descriptor.type == FombokFieldType.money) {
      // Money is filled from the right: leading zeros of the mask (as in
      // `0,01`) are padding, not text the user typed (decision 0072). Keep
      // the same number of digits to the right of the caret instead of
      // counting digits from the left, which moved the caret into the
      // padding zero on the first digit.
      final rawSignificant = _significant.allMatches(newValue.text).length;
      final rightCount = rawSignificant - significantLeft;
      if (rightCount <= 0) {
        newOffset = masked.length;
      } else {
        var seen = 0;
        newOffset = 0;
        for (var i = masked.length - 1; i >= 0; i--) {
          if (_significant.hasMatch(masked[i])) {
            seen++;
            if (seen == rightCount) {
              newOffset = i;
              break;
            }
          }
        }
      }
    } else if (significantLeft == 0) {
      newOffset = 0;
    } else {
      var seen = 0;
      for (var i = 0; i < masked.length; i++) {
        if (_significant.hasMatch(masked[i])) {
          seen++;
          if (seen == significantLeft) {
            newOffset = i + 1;
            break;
          }
        }
      }
    }
    return TextEditingValue(
      text: masked,
      selection: TextSelection.collapsed(offset: newOffset),
    );
  }
}

/// The keyboard suited to the type of [descriptor].
///
/// [descriptor] is the field descriptor; returns the `TextInputType` the
/// widget uses as `keyboardType`: email for email, phone for phone, number
/// for money and numeric documents, text for the types that accept letters.
TextInputType fombokKeyboardTypeFor(FombokFieldDescriptor descriptor) {
  return switch (descriptor.type) {
    FombokFieldType.email => TextInputType.emailAddress,
    FombokFieldType.phone => TextInputType.phone,
    FombokFieldType.money ||
    FombokFieldType.cpf ||
    FombokFieldType.date ||
    FombokFieldType.ssn ||
    FombokFieldType.ein ||
    FombokFieldType.siren ||
    FombokFieldType.siret ||
    FombokFieldType.jpCorporateNumber => TextInputType.number,
    FombokFieldType.cnpj ||
    FombokFieldType.postalCode ||
    FombokFieldType.dni ||
    FombokFieldType.nie ||
    FombokFieldType.cnUnifiedSocialCreditCode ||
    FombokFieldType.text => TextInputType.text,
  };
}

/// A text field bound to one model field through its generated descriptor
/// (decisions 0035 and 0067).
///
/// [modelKey] is the name of the `@FombokModel` class and [field] is the
/// field name; together they resolve the generated descriptor (`Model.field`)
/// that brings the mask, the parser, the output formatter, the locale and the
/// validation of the model annotation. The public surface carries no
/// descriptor and no locale: both come from the model.
///
/// The widget has no label of its own (decision 0070): the caller places a
/// normal Flutter `Text` above the field and wraps the field in
/// `Semantics(label: ...)` so the visible label is the accessible name of the
/// input (decision 0082). The placeholder comes from the generated descriptor
/// ([FombokFieldDescriptor.resolvedPlaceholder]) unless [placeholder]
/// overrides it; it is drawn as an `ExcludeSemantics` hint widget so the
/// placeholder never becomes the accessible name (decision 0082).
///
/// ```dart
/// Column(
///   crossAxisAlignment: CrossAxisAlignment.start,
///   children: [
///     const Text('Phone'),
///     FombokTextField(
///       modelKey: 'UserRequest',
///       field: 'phone',
///       controller: phoneController,
///       validateKey: FombokValidateKey.submit,
///       typeError: FombokTypeError.invalid,
///     ),
///   ],
/// )
/// ```
class FombokTextField extends StatefulWidget {
  /// Creates the field for the model field named by [modelKey] and [field].
  ///
  /// [modelKey] and [field] resolve the generated descriptor from
  /// [FombokFieldDescriptorRegistry]. [controller] is optional; when omitted
  /// the widget owns its controller and starts from [initialValue] formatted
  /// with the descriptor. [placeholder] overrides the default hint of the
  /// descriptor (decision 0070). [validateKey] chooses when validation fires
  /// and [typeError] what category of error is reported (decision 0067).
  /// [onChanged] receives a [FombokFieldValue] on every edit and [onSaved] is
  /// called by the enclosing form with the masked text. [enabled] disables
  /// the field when false.
  const FombokTextField({
    super.key,
    required this.modelKey,
    required this.field,
    this.controller,
    this.initialValue,
    this.enabled = true,
    this.validateKey = FombokValidateKey.submit,
    this.typeError = FombokTypeError.invalid,
    this.placeholder,
    this.onChanged,
    this.onSaved,
  });

  /// Name of the model class that declares the field, for example
  /// `UserRequest`.
  final String modelKey;

  /// Name of the field in the model class, for example `phone`.
  final String field;

  /// External controller. When omitted the field owns its controller.
  final TextEditingController? controller;

  /// Existing value shown formatted with the output formatter of the type.
  ///
  /// Only used when the widget owns its controller; an external [controller]
  /// keeps its own text.
  final Object? initialValue;

  /// Whether the field accepts input and focus. True by default.
  final bool enabled;

  /// When the validation error fires (decision 0067).
  final FombokValidateKey validateKey;

  /// Category of the error the field reports (decision 0067). The message
  /// comes from the field annotation of the model.
  final FombokTypeError typeError;

  /// Optional placeholder shown inside the empty field (decision 0070).
  /// When null the default placeholder of the descriptor type and locale is
  /// used; when informed it overrides that default.
  final String? placeholder;

  /// Called on every edit with the masked text, the parsed value and the
  /// violations of the current text.
  ///
  /// Editing the field also clears the stored server message of this field.
  final ValueChanged<FombokFieldValue>? onChanged;

  /// Called by the enclosing form on save with the masked text.
  final FormFieldSetter<String>? onSaved;

  /// Creates the state of the field.
  @override
  State<FombokTextField> createState() => _FombokTextFieldState();
}

class _FombokTextFieldState extends State<FombokTextField>
    with AutomaticKeepAliveClientMixin<FombokTextField> {
  late TextEditingController _controller;
  late bool _ownsController;
  late final FocusNode _focusNode;
  final GlobalKey<FormFieldState<String>> _fieldKey =
      GlobalKey<FormFieldState<String>>();
  bool _hasFocus = false;

  /// Keeps the field mounted when it scrolls out of a lazy list, so the text,
  /// the controller and the validation error survive recycling (decision 0077).
  @override
  bool get wantKeepAlive => true;

  FombokFieldDescriptor _resolve() =>
      FombokFieldDescriptorRegistry.resolve(widget.modelKey, widget.field);

  String _initialTextFor(
    FombokFieldDescriptor descriptor,
    Object? initialValue,
  ) => initialValue == null ? '' : descriptor.format(initialValue);

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    if (widget.controller == null) {
      final initial = widget.initialValue == null
          ? ''
          : _initialTextFor(_resolve(), widget.initialValue);
      _controller = TextEditingController(text: initial);
    } else {
      _controller = widget.controller!;
    }
    _focusNode = FocusNode()..addListener(_handleFocusChange);
    FombokServerErrors.addListener(_handleServerErrorsChanged);
    FombokModelValues.addListener(_handleServerErrorsChanged);
  }

  void _handleServerErrorsChanged() {
    if (!mounted) {
      return;
    }
    final binding = SchedulerBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      // A model value can change while the tree is being unmounted (for
      // example the screen clearing its model values in dispose). Rebuild
      // after the frame instead of marking a locked element dirty.
      binding.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {});
        }
      });
      return;
    }
    setState(() {});
  }

  void _handleFocusChange() {
    if (_focusNode.hasFocus) {
      _hasFocus = true;
      return;
    }
    final lostFocus = _hasFocus;
    _hasFocus = false;
    if (lostFocus && widget.validateKey == FombokValidateKey.blur) {
      _fieldKey.currentState?.validate();
    }
  }

  @override
  void didUpdateWidget(FombokTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (_ownsController) {
        _controller.dispose();
      }
      _ownsController = widget.controller == null;
      if (_ownsController) {
        final initial = widget.initialValue == null
            ? ''
            : _initialTextFor(_resolve(), widget.initialValue);
        _controller = TextEditingController(text: initial);
      } else {
        _controller = widget.controller!;
      }
      return;
    }
    final fieldChanged =
        widget.modelKey != oldWidget.modelKey ||
        widget.field != oldWidget.field;
    final initialChanged =
        widget.initialValue != oldWidget.initialValue ||
        (widget.initialValue != null && fieldChanged);
    if (_ownsController && initialChanged) {
      final text = _initialTextFor(_resolve(), widget.initialValue);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _controller.text == text) {
          return;
        }
        _controller.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      });
    }
  }

  @override
  void dispose() {
    FombokServerErrors.removeListener(_handleServerErrorsChanged);
    FombokModelValues.removeListener(_handleServerErrorsChanged);
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  List<String> _violationsOf(FombokFieldDescriptor descriptor, String raw) {
    if (widget.typeError == FombokTypeError.server) {
      return const <String>[];
    }
    final parsed = descriptor.parse(raw);
    final violations = descriptor.validate(parsed ?? raw);
    if (widget.typeError == FombokTypeError.required) {
      return violations
          .where((code) => code == 'required' || code == 'notNull')
          .toList(growable: false);
    }
    return violations;
  }

  String? _validate(FombokFieldDescriptor descriptor, String? raw) {
    final violations = _violationsOf(descriptor, raw ?? '');
    if (violations.isEmpty) {
      return null;
    }
    for (final violation in violations) {
      final constraintMessage = _constraintMessageFor(descriptor, violation);
      if (constraintMessage != null) {
        return constraintMessage;
      }
    }
    final message = descriptor.message;
    if (message != null) {
      return message;
    }
    if (descriptor.capturesServerMessages) {
      return descriptor.defaultMessageFor(violations.first);
    }
    return violations.first;
  }

  String? _constraintMessageFor(
    FombokFieldDescriptor descriptor,
    String violation,
  ) {
    final kind = switch (violation) {
      'notNull' => FombokConstraintKind.notNull,
      'size' => FombokConstraintKind.size,
      'email' => FombokConstraintKind.email,
      'pattern' => FombokConstraintKind.pattern,
      _ => null,
    };
    if (kind == null) {
      return null;
    }
    for (final constraint in descriptor.constraints) {
      if (constraint.kind == kind && constraint.message != null) {
        return constraint.message;
      }
    }
    return null;
  }

  FombokLocalDate? _currentGraphicDate(FombokFieldDescriptor descriptor) {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      return null;
    }
    final iso = descriptor.parse(raw);
    if (iso == null) {
      return null;
    }
    try {
      return FombokLocalDate.parse(iso);
    } on FormatException {
      return null;
    }
  }

  Future<void> _openGraphicCalendar(FombokFieldDescriptor descriptor) async {
    if (!widget.enabled) {
      return;
    }
    final selection = await _fombokShowDatePicker(
      context,
      descriptor: descriptor,
      initialDate: _currentGraphicDate(descriptor),
    );
    if (mounted && widget.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.enabled) {
          _focusNode.requestFocus();
        }
      });
    }
    if (!mounted || selection == null) {
      return;
    }
    if (selection.cleared) {
      _clearGraphicValue(descriptor);
      return;
    }
    final date = selection.date;
    if (date == null) {
      return;
    }
    final text = descriptor.format(date);
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {});
    _handleChanged(descriptor, text);
  }

  void _clearGraphicValue(FombokFieldDescriptor descriptor) {
    _controller.value = const TextEditingValue();
    setState(() {});
    _handleChanged(descriptor, '');
  }

  void _handleChanged(FombokFieldDescriptor descriptor, String raw) {
    FombokServerErrors.clearField(widget.modelKey, widget.field);
    final fieldState = _fieldKey.currentState;
    if (fieldState != null && fieldState.hasError) {
      // A local error already on screen is revalidated as the user edits the
      // field, so it disappears once the value is corrected (decision 0077).
      fieldState.validate();
    }
    final onChanged = widget.onChanged;
    if (onChanged == null) {
      return;
    }
    onChanged(
      FombokFieldValue(
        text: raw,
        parsed: descriptor.parse(raw),
        violations: _violationsOf(descriptor, raw),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final descriptor = _resolve();
    final showsServerMessage =
        descriptor.capturesServerMessages ||
        widget.typeError == FombokTypeError.server;
    final serverMessage = showsServerMessage
        ? FombokServerErrors.messageFor(widget.modelKey, widget.field)
        : null;
    final hintText = widget.placeholder ?? descriptor.resolvedPlaceholder;
    final theme = Theme.of(context);
    final hintStyle =
        theme.inputDecorationTheme.hintStyle ??
        theme.textTheme.bodyLarge?.copyWith(color: theme.hintColor);
    final hintWidget = hintText == null || hintText.isEmpty
        ? null
        : ExcludeSemantics(
            child: Text(
              hintText,
              style: hintStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          );
    final graphicDate =
        descriptor.type == FombokFieldType.date && descriptor.graphicCalendar;
    if (graphicDate) {
      final symbols = _fombokCalendarSymbolsFor(
        descriptor.resolvedCalendarLocale,
      );
      final showClear = descriptor.optional && _controller.text.isNotEmpty;
      return TextFormField(
        key: _fieldKey,
        controller: _controller,
        focusNode: _focusNode,
        enabled: widget.enabled,
        readOnly: true,
        keyboardType: fombokKeyboardTypeFor(descriptor),
        inputFormatters: [FombokFieldInputFormatter(descriptor)],
        autovalidateMode: widget.validateKey == FombokValidateKey.typing
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        validator: (raw) => _validate(descriptor, raw),
        forceErrorText: serverMessage,
        onTap: widget.enabled
            ? () => _openGraphicCalendar(descriptor)
            : null,
        onSaved: widget.onSaved,
        decoration: InputDecoration(
          hint: hintWidget,
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showClear)
                IconButton(
                  key: ValueKey(
                    'fombok_calendar_clear_${widget.modelKey}_${widget.field}',
                  ),
                  tooltip: symbols.clearLabel,
                  icon: const Icon(Icons.close),
                  onPressed: widget.enabled
                      ? () => _clearGraphicValue(descriptor)
                      : null,
                ),
              IconButton(
                key: ValueKey(
                  'fombok_calendar_open_${widget.modelKey}_${widget.field}',
                ),
                tooltip: symbols.calendarLabel,
                icon: const Icon(Icons.calendar_today_outlined),
                onPressed: widget.enabled
                    ? () => _openGraphicCalendar(descriptor)
                    : null,
              ),
            ],
          ),
        ),
      );
    }
    return TextFormField(
      key: _fieldKey,
      controller: _controller,
      focusNode: _focusNode,
      enabled: widget.enabled,
      keyboardType: fombokKeyboardTypeFor(descriptor),
      inputFormatters: [FombokFieldInputFormatter(descriptor)],
      autovalidateMode: widget.validateKey == FombokValidateKey.typing
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      validator: (raw) => _validate(descriptor, raw),
      forceErrorText: serverMessage,
      onChanged: (raw) => _handleChanged(descriptor, raw),
      onSaved: widget.onSaved,
      decoration: InputDecoration(hint: hintWidget),
    );
  }
}
