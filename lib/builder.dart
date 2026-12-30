/// Builder entrypoint for build_runner.
///
/// Two builders ship with Fombok: the per file generator and the registry
/// generator. Both are declared in build.yaml and enabled by the project that
/// installs Fombok.
library;

import 'package:build/build.dart';
import 'package:fombok/src/builder/fombok_builders.dart';

/// Builds the mapper or the client implementation of one listed file.
Builder fombokSourceBuilder(BuilderOptions options) =>
    fombokSourceBuilderFromProject();

/// Builds `fombok_registry.dart`, the single import point (decision 0039).
Builder fombokRegistryBuilder(BuilderOptions options) =>
    fombokRegistryBuilderFromProject();
