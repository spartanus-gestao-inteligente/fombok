import 'dart:convert';
import 'dart:io';

import 'flutter_sdk_root.dart';

/// The Flutter release of the running SDK.
///
/// Reads the version metadata of the Flutter root that owns the executing
/// Dart SDK. When the process runs on a standalone Dart SDK and no Flutter
/// release exists, the Dart SDK version is returned instead.
String runningFlutterVersion() {
  final root = _flutterRoot();
  if (root != null) {
    final fromJson = _versionFromJson(root);
    if (fromJson != null) {
      return fromJson;
    }
    final fromFile = _versionFromFile(root);
    if (fromFile != null) {
      return fromFile;
    }
  }
  return Platform.version;
}

String? _flutterRoot() => fombokTrustedFlutterRoot();

String? _versionFromJson(String root) {
  final file = File('$root/bin/cache/flutter.version.json');
  if (!file.existsSync()) {
    return null;
  }
  try {
    final decoded = jsonDecode(file.readAsStringSync());
    if (decoded is Map) {
      final value = decoded['frameworkVersion'] ?? decoded['flutterVersion'];
      if (value is String && value.trim().isNotEmpty) {
        return value;
      }
    }
  } on FormatException {
    return null;
  } on FileSystemException {
    return null;
  }
  return null;
}

String? _versionFromFile(String root) {
  final file = File('$root/version');
  if (!file.existsSync()) {
    return null;
  }
  try {
    final value = file.readAsStringSync().trim();
    return value.isEmpty ? null : value;
  } on FileSystemException {
    return null;
  }
}
