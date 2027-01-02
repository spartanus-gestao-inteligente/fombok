import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The conditional imports of the vendored Dio (decision 0053).
///
/// Decision 0053 requires the web build to compile with zero IO code in the
/// bundle, and requires that to be enforced instead of assumed. The build
/// output itself is checked where a web build runs; this file is the cheap
/// sentinel that fails the moment a platform import of the vendored Dio stops
/// being conditional.
const String _vendoredDio = 'lib/src/vendor/dio';

/// The files reachable from a web build of the vendored Dio. None of them may
/// import dart:io or any other IO only library unconditionally.
const List<String> _sharedFiles = [
  'src/dio.dart',
  'src/adapter.dart',
  'src/dio_mixin.dart',
  'src/multipart_file.dart',
  'src/compute/compute.dart',
  'src/dio/dio_for_browser.dart',
  'src/adapters/browser_adapter.dart',
  'src/multipart_file/browser_multipart_file.dart',
  'src/progress_stream/browser_progress_stream.dart',
  'src/compute/compute_web.dart',
];

/// The files that only a native build reaches. These are the only places where
/// an unconditional dart:io import is allowed.
const List<String> _ioOnlyFiles = [
  'src/dio/dio_for_native.dart',
  'src/adapters/io_adapter.dart',
  'src/multipart_file/io_multipart_file.dart',
];

String _read(String relativePath) =>
    File('$_vendoredDio/$relativePath').readAsStringSync();

String _readFlat(String relativePath) =>
    _read(relativePath).replaceAll(RegExp(r'\s+'), ' ');

void main() {
  group('the vendored Dio keeps its platform imports conditional', () {
    test('every web reachable file exists', () {
      for (final file in _sharedFiles) {
        expect(
          File('$_vendoredDio/$file').existsSync(),
          isTrue,
          reason: '$_vendoredDio/$file is part of the vendored Dio of 0053',
        );
      }
    });

    test('the web reachable files import no IO only library', () {
      for (final file in _sharedFiles) {
        final source = _read(file);
        for (final forbidden in ["import 'dart:io'", "import 'dart:isolate'"]) {
          expect(
            source.contains(forbidden),
            isFalse,
            reason:
                '$_vendoredDio/$file is reachable from a web build and '
                'must not carry $forbidden',
          );
        }
      }
    });

    test('the platform choice stays behind conditional imports', () {
      final dio = _readFlat('src/dio.dart');
      expect(dio, contains("import 'dio/dio_for_native.dart'"));
      expect(
        dio,
        contains("if (dart.library.js_interop) 'dio/dio_for_browser.dart'"),
      );
      expect(
        dio,
        contains("if (dart.library.html) 'dio/dio_for_browser.dart'"),
      );

      final adapter = _readFlat('src/adapter.dart');
      expect(
        adapter,
        contains(
          "if (dart.library.js_interop) 'adapters/browser_adapter.dart'",
        ),
      );
      expect(
        adapter,
        contains(
          "if (dart.library.html) 'adapters/browser_adapter.dart' as adapter;",
        ),
      );

      final multipart = _readFlat('src/multipart_file.dart');
      expect(
        multipart,
        contains(
          "if (dart.library.js_interop) 'multipart_file/browser_multipart_file.dart'",
        ),
      );

      final compute = _readFlat('src/compute/compute.dart');
      expect(
        compute,
        contains("if (dart.library.js_interop) 'compute_web.dart'"),
      );

      final mixin = _readFlat('src/dio_mixin.dart');
      expect(
        mixin,
        contains(
          "if (dart.library.js_interop) 'progress_stream/browser_progress_stream.dart'",
        ),
      );
    });

    test('only the io only files import dart:io unconditionally', () {
      for (final file in _ioOnlyFiles) {
        expect(
          _read(file).contains("import 'dart:io'"),
          isTrue,
          reason: '$_vendoredDio/$file is the native side of the adapter',
        );
      }

      final allDartFiles = Directory(_vendoredDio)
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'));
      final unconditionalIo = <String>[];
      for (final file in allDartFiles) {
        if (!file.readAsStringSync().contains("import 'dart:io'")) {
          continue;
        }
        final relative = file.path
            .substring(
              file.path.indexOf(_vendoredDio) + _vendoredDio.length + 1,
            )
            .replaceAll('\\', '/');
        unconditionalIo.add(relative);
      }
      unconditionalIo.sort();

      expect(
        unconditionalIo,
        unorderedEquals(_ioOnlyFiles),
        reason:
            'decision 0053: dart:io must appear only in the files a web '
            'build never reaches',
      );
    });

    test('the browser adapter reaches the vendored web adapter package', () {
      expect(
        _read('src/dio/dio_for_browser.dart'),
        contains(
          'package:fombok/src/vendor/dio_web_adapter/dio_web_adapter.dart',
        ),
      );
    });
  });
}
