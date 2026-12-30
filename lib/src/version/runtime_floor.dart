import 'fombok_version_floor_exception.dart';
import 'fombok_versions.dart';
import 'flutter_version.dart';

/// Checks the running Flutter release against the floor before any generation.
///
/// The floor of decision 0054 is a Flutter release, and the single line of
/// decision 0036 names the required and the found Flutter version.
/// [flutterVersion] is the injectable seam used by the CLI and by tests: when
/// omitted, the Flutter release of the running SDK is read. On failure the
/// caller sees that one line and nothing else.
///
/// Throws [FombokVersionFloorException] when the found version is below
/// [FombokVersions.minFlutter].
void ensureRuntimeSupported({String? flutterVersion}) {
  final found = FombokVersions.numberIn(
    flutterVersion ?? runningFlutterVersion(),
  );
  if (!FombokVersions.atLeast(found, FombokVersions.minFlutter)) {
    throw FombokVersionFloorException(FombokVersions.floorFailure(found));
  }
}
