/// Generator of the Fombok chaining helpers over Mix (decisions 0027 and 0055).
///
/// Decision 0027 replaced styled_widget with chaining helpers written by
/// Fombok on top of Mix. They are generated from the table below so the
/// surface stays small and auditable, and each helper does nothing more than
/// build one Mix styler and return the widget: it never expresses more than
/// Mix itself can express.
///
/// The switch `generate.mix` of `fombok.yaml` (decision 0055) turns the
/// library on or off: [fombokChainingLibrary] returns the source only when
/// the switch is on, so a project that keeps Mix off gets no chaining at all.
library;

import '../../builder/code_format.dart';
import '../../builder/generated_file_header.dart';

/// One chainable helper: the method signature, its documentation line and the
/// Mix expression it delegates to.
class FombokChainingMethod {
  const FombokChainingMethod({
    required this.signature,
    required this.documentation,
    required this.expression,
  });

  /// Method signature without a trailing `=>` or `;`, for example
  /// `Widget padding(double value)`.
  final String signature;

  /// One doc line, written without the leading `///`.
  final String documentation;

  /// The expression the method returns, built on Mix.
  final String expression;
}

/// The generated chaining helpers, in emission order. Every entry delegates
/// to a Mix styler: nothing here invents a style that Mix cannot express.
const List<FombokChainingMethod> fombokChainingMethods = [
  FombokChainingMethod(
    signature: 'Widget padding(double value)',
    documentation: 'Pads this widget on every side.',
    expression: 'BoxStyler().padding(EdgeInsetsGeometryMix.all(value)).call(child: this)',
  ),
  FombokChainingMethod(
    signature: 'Widget paddingHorizontal(double value)',
    documentation: 'Pads this widget on the left and on the right.',
    expression:
        'BoxStyler()'
        '.padding(EdgeInsetsGeometryMix.horizontal(value))'
        '.call(child: this)',
  ),
  FombokChainingMethod(
    signature: 'Widget paddingVertical(double value)',
    documentation: 'Pads this widget on the top and on the bottom.',
    expression:
        'BoxStyler()'
        '.padding(EdgeInsetsGeometryMix.vertical(value))'
        '.call(child: this)',
  ),
  FombokChainingMethod(
    signature: 'Widget margin(double value)',
    documentation: 'Adds a margin on every side of this widget.',
    expression: 'BoxStyler().margin(EdgeInsetsGeometryMix.all(value)).call(child: this)',
  ),
  FombokChainingMethod(
    signature: 'Widget marginHorizontal(double value)',
    documentation: 'Adds a margin on the left and on the right.',
    expression:
        'BoxStyler()'
        '.margin(EdgeInsetsGeometryMix.horizontal(value))'
        '.call(child: this)',
  ),
  FombokChainingMethod(
    signature: 'Widget marginVertical(double value)',
    documentation: 'Adds a margin on the top and on the bottom.',
    expression:
        'BoxStyler()'
        '.margin(EdgeInsetsGeometryMix.vertical(value))'
        '.call(child: this)',
  ),
  FombokChainingMethod(
    signature: 'Widget center()',
    documentation:
        'Centers this widget in the space it is given and shrinks to the '
        'child when the constraints are loose.',
    expression:
        'BoxStyler()'
        '.wrap('
        'WidgetModifierConfig.align('
        'alignment: Alignment.center, widthFactor: 1, heightFactor: 1))'
        '.call(child: this)',
  ),
  FombokChainingMethod(
    signature: 'Widget alignment(AlignmentGeometry value)',
    documentation: 'Aligns this widget with [value].',
    expression: 'BoxStyler().alignment(value).call(child: this)',
  ),
  FombokChainingMethod(
    signature: 'Widget backgroundColor(Color value)',
    documentation: 'Paints the background of this widget with [value].',
    expression: 'BoxStyler().color(value).call(child: this)',
  ),
  FombokChainingMethod(
    signature: 'Widget width(double value)',
    documentation:
        'Fixes the width of this widget to [value]. On a SizedBox literal the '
        'SizedBox.width getter wins over this helper, so type the receiver as '
        'Widget or call it after another helper.',
    expression: 'BoxStyler().width(value).call(child: this)',
  ),
  FombokChainingMethod(
    signature: 'Widget height(double value)',
    documentation:
        'Fixes the height of this widget to [value]. On a SizedBox literal the '
        'SizedBox.height getter wins over this helper, so type the receiver as '
        'Widget or call it after another helper.',
    expression: 'BoxStyler().height(value).call(child: this)',
  ),
  FombokChainingMethod(
    signature: 'Widget size(double width, double height)',
    documentation: 'Fixes the width and the height of this widget.',
    expression: 'BoxStyler().size(width, height).call(child: this)',
  ),
  FombokChainingMethod(
    signature: 'Widget borderRadius(double radius)',
    documentation:
        'Rounds the four corners with [radius] and clips the content to '
        'them.',
    expression:
        'BoxStyler()'
        '.borderRadius(BorderRadiusMix.circular(radius))'
        '.clipBehavior(Clip.antiAlias)'
        '.call(child: this)',
  ),
];

/// The import of the Mix surface, always by its Fombok vendor path: the
/// consumer never depends on the public Mix package (decisions 0040 and 0055).
const String fombokChainingMixImport = 'package:fombok/src/vendor/mix/mix.dart';

/// The Flutter import the chaining helpers need.
const String fombokChainingFlutterImport = 'package:flutter/widgets.dart';

/// The source file the chaining library is generated from, written in its
/// header (decision 0034): the helper table of this generator.
const String fombokChainingSource =
    'lib/src/ui/chaining/fombok_chaining_generator.dart';

/// The complete source of the chaining library.
///
/// The output is deterministic: the same table always produces the same text,
/// so the checked in copy and the generated copy are compared as text.
String fombokChainingCode() {
  final buffer = StringBuffer()
    ..write(generatedFileHeader(fombokChainingSource))
    ..write('// ignore_for_file: implementation_imports\n')
    ..write('//\n')
    ..write('// Fombok chaining over Mix (decisions 0027 and 0055).\n')
    ..write(
      '// Every helper builds one Mix styler and returns the widget. It\n',
    )
    ..write('// never expresses more than Mix itself can express.\n')
    ..write('library;\n')
    ..write('\n')
    ..write("import '$fombokChainingFlutterImport'\n")
    ..write('    show Alignment, AlignmentGeometry, Clip, Color, Widget;\n')
    ..write('\n')
    ..write("import '$fombokChainingMixImport'\n")
    ..write(
      '    show BorderRadiusMix, BoxStyler, EdgeInsetsGeometryMix, '
      'WidgetModifierConfig;\n',
    )
    ..write('\n')
    ..write('/// Chainable helpers on any widget, backed by Mix.\n')
    ..write('extension FombokWidgetChaining on Widget {\n');
  for (final method in fombokChainingMethods) {
    buffer
      ..write('  /// ${method.documentation}\n')
      ..write('  ${method.signature} => ${method.expression};\n');
    if (method != fombokChainingMethods.last) {
      buffer.write('\n');
    }
  }
  buffer.write('}\n');
  return formatGeneratedCode(buffer.toString(), fombokRegistrySource);
}

/// The chaining library source only when Mix is enabled in `fombok.yaml`.
///
/// Returns null when `generate.mix` is false, which is the default of
/// decision 0055: nothing of Flutter is generated for a project that did not
/// opt into styling.
String? fombokChainingLibrary({required bool mixEnabled}) =>
    mixEnabled ? fombokChainingCode() : null;
