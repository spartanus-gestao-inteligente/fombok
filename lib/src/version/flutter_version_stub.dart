import 'fombok_versions.dart';

/// The floor check never runs in a web build; report the floor so the pure
/// check passes if it is ever reached.
String runningFlutterVersion() => FombokVersions.minFlutter;
