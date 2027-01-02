import 'dart:io';

import 'package:path/path.dart' as p;

/// Writes files inside the project root and refuses symbolic link escapes
/// (decision 0081).
///
/// Before writing, the target path and its existing ancestors are resolved
/// with `resolveSymbolicLinksSync`. A target that is itself a symbolic link,
/// or whose real path leaves the real project root, is refused with a
/// [FileSystemException], so a hostile `.vscode/settings.json`, `pubspec.yaml`
/// or `fombok.yaml` link cannot overwrite a file outside the project.
class FombokSafeFileWriter {
  const FombokSafeFileWriter._();

  /// Writes [content] to [targetPath], which must stay inside [rootPath].
  static void writeString(String rootPath, String targetPath, String content) {
    final root = _realRoot(rootPath);
    final target = p.normalize(p.absolute(targetPath));
    _ensureSafe(root, target);
    File(target).parent.createSync(recursive: true);
    _ensureSafe(root, target);
    File(target).writeAsStringSync(content);
  }

  /// Writes [content] to [targetPath] through a temporary file in the same
  /// folder and renames it over the target, so a concurrent reader never sees
  /// a partially written file. The target must stay inside [rootPath], with
  /// the same symbolic link rules as [writeString].
  static void writeStringAtomically(
    String rootPath,
    String targetPath,
    String content,
  ) {
    final root = _realRoot(rootPath);
    final target = p.normalize(p.absolute(targetPath));
    _ensureSafe(root, target);
    File(target).parent.createSync(recursive: true);
    final temporary = File('$target.fombok.tmp');
    _ensureSafe(root, temporary.path);
    temporary.writeAsStringSync(content, flush: true);
    temporary.renameSync(target);
  }

  static String _realRoot(String rootPath) {
    final directory = Directory(rootPath);
    if (!directory.existsSync()) {
      throw FileSystemException('Project root does not exist', rootPath);
    }
    return p.normalize(directory.resolveSymbolicLinksSync());
  }

  static void _ensureSafe(String realRoot, String target) {
    final type = FileSystemEntity.typeSync(target, followLinks: false);
    if (type == FileSystemEntityType.link) {
      throw FileSystemException(
        'Refused to write through a symbolic link inside the project',
        target,
      );
    }
    final resolved = _resolveTarget(target);
    if (!p.isWithin(realRoot, resolved) && !p.equals(realRoot, resolved)) {
      throw FileSystemException(
        'Refused to write outside the project root',
        target,
      );
    }
  }

  static String _resolveTarget(String target) {
    final type = FileSystemEntity.typeSync(target, followLinks: false);
    if (type != FileSystemEntityType.notFound) {
      try {
        return p.normalize(File(target).resolveSymbolicLinksSync());
      } on FileSystemException {
        throw FileSystemException(
          'Refused to write through an unresolved symbolic link',
          target,
        );
      }
    }
    final suffix = <String>[];
    var current = p.dirname(target);
    while (true) {
      final ancestorType = FileSystemEntity.typeSync(
        current,
        followLinks: false,
      );
      if (ancestorType != FileSystemEntityType.notFound) {
        final realAncestor = Directory(current).resolveSymbolicLinksSync();
        return p.normalize(
          p.joinAll(<String>[realAncestor, ...suffix.reversed]),
        );
      }
      suffix.add(p.basename(current));
      final parent = p.dirname(current);
      if (parent == current) {
        throw FileSystemException(
          'Refused to write to an unresolved project path',
          target,
        );
      }
      current = parent;
    }
  }
}
