/// The registry: one generated file that exports every generated library
/// (decision 0039).
library;

import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/naming/fombok_generated_names.dart';

import 'generated_file_header.dart';

/// Builds the text of `fombok_registry.dart` for [config] and the resolved
/// [enabledPaths] (decisions 0039 and 0060).
///
/// The order is deterministic: the generated file names sorted as text, so
/// two runs over the same configuration produce the same file.
String fombokRegistryCode(
  FombokConfig config, {
  List<String> enabledPaths = const <String>[],
}) {
  final names = enabledPaths.map(FombokGeneratedNames.fileNameFor).toList()
    ..sort();
  if (config.generate.mix) {
    names.add('fombok_chaining.dart');
  }

  final buffer = StringBuffer()
    ..write(generatedFileHeader(fombokRegistrySource))
    ..write('//\n')
    ..write('// The single import point of the generated code (decision 0039).\n')
    ..write('// The application imports only this file, never the folder by hand.\n')
    ..write('\n');

  if (names.isEmpty) {
    buffer.write('// No eligible model was found under lib/.\n');
  } else {
    for (final name in names) {
      buffer.write("export '$name';\n");
    }
    buffer.write('\n');
  }

  buffer
    ..write('/// The generated files of this project, in export order.\n')
    ..write('const List<String> fombokGeneratedFiles = <String>[\n');
  for (final name in names) {
    buffer.write("  '$name',\n");
  }
  buffer.write('];\n');
  return buffer.toString();
}
