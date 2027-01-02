/// Creates the global translation template on CLI start (decision 0094).
library;

import 'dart:io';

import 'package:path/path.dart' as p;

import '../translations/fombok_translations_names.dart';
import '../translations/fombok_translations_yaml.dart';
import '../util/safe_file_writer.dart';
import 'fombok_config.dart';

/// Creates `fombok_translations.yaml` at the project root when
/// `generate.translations` is true and the file does not exist yet.
///
/// Existing files are never overwritten, so the developer's translations are
/// preserved. When the option is false nothing is created. Returns true when
/// the template was written.
bool fombokEnsureTranslationsTemplate(
  Directory projectRoot,
  FombokConfig config,
) {
  if (!config.generate.translations) {
    return false;
  }
  final file = File(p.join(projectRoot.path, fombokTranslationsFileName));
  if (file.existsSync()) {
    return false;
  }
  FombokSafeFileWriter.writeString(
    projectRoot.path,
    file.path,
    fombokTranslationsTemplate,
  );
  return true;
}
