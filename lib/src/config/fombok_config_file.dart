import 'dart:io';

import 'package:path/path.dart' as p;

import 'fombok_config.dart';
import 'fombok_config_exception.dart';
import 'fombok_config_parser.dart';
import '../util/safe_file_writer.dart';
import 'fombok_config_template.dart';

/// Reads and writes `fombok.yaml` on disk, for the CLI.
class FombokConfigFile {
  const FombokConfigFile._();

  static File fileIn(Directory projectRoot) =>
      File(p.join(projectRoot.path, fombokConfigFileName));

  /// Whether the project has its `fombok.yaml`.
  static bool exists(Directory projectRoot) => fileIn(projectRoot).existsSync();

  /// Reads and parses the file. Throws [FombokConfigException] when the file
  /// is missing, so a caller decides between an explained stop and a template.
  static FombokConfig read(Directory projectRoot) {
    final file = fileIn(projectRoot);
    if (!file.existsSync()) {
      throw FombokConfigException(
        'fombok.yaml is not here (looked in ${projectRoot.path}). '
        'Run "fombok start -g" first.',
      );
    }
    return FombokConfigParser.parse(file.readAsStringSync());
  }

  /// Writes the template, all switches off (decision 0043). Never overwrites:
  /// the file is the developer's configuration, so an existing file is kept.
  static bool writeTemplate(Directory projectRoot) {
    final file = fileIn(projectRoot);
    if (file.existsSync()) {
      return false;
    }
    FombokSafeFileWriter.writeString(
      projectRoot.path,
      file.path,
      fombokConfigTemplate,
    );
    return true;
  }
}
