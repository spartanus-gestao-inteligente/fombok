import 'dart:io' show Platform;

import 'fombok_version_floor_exception.dart';
import 'fombok_versions.dart';

/// Checks the running Dart SDK against the floor before any generation work.
///
/// The floor of decision 0054 is a Flutter release; the Dart SDK that ships
/// with it is the runtime the generator actually uses, so the check compares
/// the executing Dart version with [FombokVersions.minDart]. On failure the
/// caller sees the single line of decision 0036 naming the floor and the
/// version found.
void ensureRuntimeSupported({String? dartVersion}) {
  final found = dartVersion == null
      ? FombokVersions.numberIn(Platform.version)
      : FombokVersions.numberIn(dartVersion);
  if (!FombokVersions.atLeast(found, FombokVersions.minDart)) {
    throw FombokVersionFloorException(FombokVersions.floorFailure(found));
  }
}
