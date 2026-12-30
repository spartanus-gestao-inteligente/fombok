import 'package:dart_style/dart_style.dart';

import 'fombok_generation_exception.dart';

/// Formats generated code with the Dart formatter, as the vendored builders
/// do, so the output is stable text and the golden tests of decision 0051 can
/// compare it byte by byte.
String formatGeneratedCode(String code, String sourcePath) {
  try {
    return DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    ).format(code);
  } on FormatterException catch (error) {
    throw FombokGenerationException(
      '$sourcePath: the generated code is not valid Dart, so it was not '
      'written. This is a Fombok defect. Details: ${error.message}',
    );
  }
}
