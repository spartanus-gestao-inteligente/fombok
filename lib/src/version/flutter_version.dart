/// Reads the Flutter release of the running SDK (decision 0054).
///
/// The core entrypoint stays portable (decision 0053), so the platform reader
/// lives behind a conditional export: the Dart VM reads the version files of
/// the Flutter SDK that owns the executing Dart SDK, and the web build uses a
/// stub because a build machine check never runs in a browser.
library;

export 'flutter_version_stub.dart'
    if (dart.library.io) 'flutter_version_io.dart';
