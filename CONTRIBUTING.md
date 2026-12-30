# Contributing to Fombok

Thank you for helping Fombok. This guide covers everything needed to build and
test the repository. The project follows the decisions recorded under the
project decision folder; when a rule is unclear, open an issue before writing
code.

## Requirements

- Flutter 3.50.4 or newer, with Dart 3.14.4 or newer. This is the effective
  floor, enforced at runtime by the CLI and by the builder.
- The package `environment` accepts the ten stable releases behind the floor,
  down to Flutter 3.47.4 and Dart 3.13.3, so `flutter pub get` resolves on an
  older stable, but `fombok start -g`, `fombok start` and generation still
  refuse there with the floor message. Analyze, test and build the repository
  on Flutter 3.50.4 or newer.
- A POSIX shell. On Windows use WSL or Git Bash.

## Checkout and dependencies

```sh
git clone https://github.com/spartanus-gestao-inteligente/fombok.git
cd fombok
flutter pub get
```

## Generate before testing

The generated code under `lib/fombok_generated/` is not committed. Every fresh
checkout generates it first, and the generator must be rerun after a model, a
client, the configuration or a generator template changes. Fombok discovers
every eligible model under `lib/` automatically (decision 0060); `fombok.yaml`
only lists what to exclude, the optional per file overrides and the generator
switches:

```sh
dart run build_runner build --delete-conflicting-outputs
```

The same step runs in CI before analysis and tests.

## Analyze and test

```sh
flutter analyze
flutter test
```

`flutter test` covers the whole suite, including the widget tests under
`test/ui` that need the Flutter test binding; the Flutter SDK pins `test_api`
0.7.12 and every suite imports `package:flutter_test`. The golden tests
regenerate the code in an isolated temporary copy of the package and compare it
with `test/golden/`.

When a generated shape changes on purpose, regenerate the working tree and
update the golden files together with the generator change:

```sh
dart run build_runner build --delete-conflicting-outputs
cp lib/fombok_generated/models/example__user_model.generated.dart \
   test/golden/models/example__user_model.generated.dart.golden
```

The golden files mirror the category folders of decision 0067 under
`test/golden/` (`models/`, `enums/`, `validations/`, `api/` and the root
`fombok_registry.dart.golden`).

Repeat for each changed file in the golden set and review the diff.

## Example application

`example/` is a small Flutter application that consumes the package by path and
generates its own code:

```sh
cd example
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

Build the three verified targets from `example/`:

```sh
flutter build apk
flutter build web --release --no-tree-shake-icons --wasm
flutter build linux
```

## Package dry-run

Before a release, check what would be published:

```sh
dart pub publish --dry-run
```

The command must finish with exit code 0 and no warnings. The published archive
excludes the local configuration, the example, tests, tooling and build caches
through `.pubignore`.

## Style rules

- Code, comments, commit messages and README text are written in English.
- No em dash character in any text, comment or document.
- Generated code is never edited by hand; change the generator instead.
- Vendored code under `lib/src/vendor/` keeps its original licence file and any
  change must be declared in `NOTICE`.
- Commits use the repository identity and carry no agent signature.

## Reporting issues

Open an issue in the repository with the Flutter version (`flutter --version`),
the `fombok.yaml` excerpt, the model or client that fails and the full generator
output when generation fails.
