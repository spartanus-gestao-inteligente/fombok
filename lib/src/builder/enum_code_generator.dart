/// Generates the enum codec of decision 0041.
///
/// For every public enum of a listed file the generator emits a codec class
/// extending [FombokEnumMapper]: UPPER_SNAKE wire value by default, a
/// case-insensitive and tolerant read, the `fombokUnknown` member as the
/// fallback that preserves the raw string, and the per enum `override` map of
/// fombok.yaml as the escape hatch for the Jackson `@JsonProperty` case.
library;

import 'package:analyzer/dart/element/element.dart';

import 'fombok_generation_exception.dart';

/// The name the unknown fallback member must carry (decision 0041).
const String fombokUnknownMemberName = 'fombokUnknown';

final RegExp _camelBoundary = RegExp(r'([a-z0-9])([A-Z])');
final RegExp _nonWord = RegExp(r'[^A-Za-z0-9]+');

/// Default wire value of an enum member: UPPER_SNAKE.
///
/// `pendingPayment` becomes `PENDING_PAYMENT` and `active` becomes `ACTIVE`.
String fombokEnumWireName(String dartName) {
  final withBoundaries = dartName.replaceAllMapped(
    _camelBoundary,
    (match) => '${match.group(1)}_${match.group(2)}',
  );
  final words = withBoundaries
      .split(_nonWord)
      .where((word) => word.isNotEmpty);
  return words.map((word) => word.toUpperCase()).join('_');
}

/// The Dart source text of the codec of one enum.
///
/// [override] is the per class entry map of fombok.yaml, from the Dart member
/// name to the custom wire string. Its keys must name real members of the
/// enum; an unknown key or a duplicate wire value is a generation error with
/// a readable message.
String fombokEnumCodecCode(
  EnumElement element, {
  required String sourcePath,
  required Map<String, String> override,
  required String prefix,
}) {
  final enumName = element.name ?? '';
  final constants = element.fields
      .where((field) => field.isEnumConstant)
      .map((field) => field.name)
      .whereType<String>()
      .toList(growable: false);

  if (!constants.contains(fombokUnknownMemberName)) {
    throw FombokGenerationException(
      '$sourcePath: enum $enumName must declare the member $fombokUnknownMemberName '
      'so an unknown back end value has a fallback that never throws '
      '(decision 0041). Add "$fombokUnknownMemberName" to the enum or remove '
      'the file from classes in fombok.yaml.',
    );
  }

  final wireToMember = <String, String>{};
  final memberToWire = <String, String>{};
  for (final constant in constants) {
    if (constant == fombokUnknownMemberName) {
      continue;
    }
    final wire = override[constant] ?? fombokEnumWireName(constant);
    if (wire.trim().isEmpty) {
      throw FombokGenerationException(
        '$sourcePath: override of "$constant" in enum $enumName is empty. '
        'Give the wire value or remove the entry from fombok.yaml.',
      );
    }
    final clash = wireToMember[wire];
    if (clash != null) {
      throw FombokGenerationException(
        '$sourcePath: members "$clash" and "$constant" of enum $enumName both '
        'map to "$wire". Give one of them a different override in fombok.yaml.',
      );
    }
    wireToMember[wire] = constant;
    memberToWire[constant] = wire;
  }

  final codecName = '$prefix${enumName}FombokCodec';
  final entries = wireToMember.entries
      .map((entry) => "'${_escape(entry.key)}': $enumName.${entry.value}")
      .join(', ');

  final buffer = StringBuffer()
    ..write('/// Codec of enum $enumName (decision 0041): UPPER_SNAKE wire\n')
    ..write('/// value, tolerant read and $fombokUnknownMemberName fallback.\n')
    ..write('class $codecName extends FombokEnumMapper<$enumName> {\n')
    ..write('  $codecName._()\n')
    ..write('    : super(\n')
    ..write('        members: const <String, $enumName>{')
    ..write(entries)
    ..write('},\n')
    ..write('        unknown: $enumName.$fombokUnknownMemberName,\n')
    ..write('      );\n\n')
    ..write('  static $codecName? _instance;\n\n')
    ..write('  static $codecName ensureInitialized() {\n')
    ..write('    if (_instance == null) {\n')
    ..write('      MapperContainer.globals.use(_instance = $codecName._());\n')
    ..write('    }\n')
    ..write('    return _instance!;\n')
    ..write('  }\n\n')
    ..write('  /// Reads a wire value into a member, tolerant of case and\n')
    ..write('  /// separator drift, falling back to $fombokUnknownMemberName.\n')
    ..write('  static $enumName fromWire(Object? value) =>\n')
    ..write('      ensureInitialized().decodeWire(value);\n\n')
    ..write('  /// Writes the member back to its wire string.\n')
    ..write('  static String? toWire($enumName value) =>\n')
    ..write('      ensureInitialized().encodeWire(value);\n')
    ..write('}\n\n')
    ..write('extension ${codecName}Extension on $enumName {\n')
    ..write('  /// The wire string of this member.\n')
    ..write('  String? get fombokWireName => $codecName.toWire(this);\n\n');
  buffer
    ..write('  /// Switches exhaustively over every member, including\n')
    ..write('  /// $fombokUnknownMemberName, which receives the preserved raw string.\n')
    ..write('  R when<R>({\n');
  for (final constant in constants) {
    if (constant == fombokUnknownMemberName) {
      buffer.write('    required R Function(String? raw) $constant,\n');
    } else {
      buffer.write('    required R Function() $constant,\n');
    }
  }
  buffer
    ..write('  }) {\n')
    ..write('    switch (this) {\n');
  for (final constant in constants) {
    if (constant == fombokUnknownMemberName) {
      buffer.write(
        '      case $enumName.$constant:\n'
        '        return $constant($codecName.ensureInitialized().unknownRaw);\n',
      );
    } else {
      buffer.write(
        '      case $enumName.$constant:\n'
        '        return $constant();\n',
      );
    }
  }
  buffer
    ..write('    }\n')
    ..write('  }\n')
    ..write('}\n');
  return buffer.toString();
}

String _escape(String value) =>
    value.replaceAll(r'\', r'\\').replaceAll("'", r"\'").replaceAll(r'$', r'\$');
