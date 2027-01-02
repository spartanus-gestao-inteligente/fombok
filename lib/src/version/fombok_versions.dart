/// Version floor of Fombok (decisions 0054, 0059, 0020 and 0036).
///
/// [minFlutter] and [minDart] are the effective floor enforced at runtime.
/// The `environment` section of pubspec.yaml accepts the ten stable releases
/// behind that floor, through [resolutionMinFlutter] and [resolutionMinDart],
/// so pub resolves on an older stable and the runtime check can explain the
/// floor with the message instead of pub refusing the package. Each pair of
/// constants must stay equal to its pubspec lower bound.
class FombokVersions {
  const FombokVersions._();

  /// The Flutter release required by this build, enforced at runtime.
  static const String minFlutter = '3.50.4';

  /// The Dart SDK required by this build, enforced at runtime.
  static const String minDart = '3.14.4';

  /// The oldest Flutter release accepted by `environment.flutter` in
  /// pubspec.yaml: ten stable releases behind [minFlutter]. Keep equal to the
  /// `environment.flutter` lower bound in pubspec.yaml.
  static const String resolutionMinFlutter = '3.47.4';

  /// The oldest Dart SDK accepted by `environment.sdk` in pubspec.yaml: the
  /// Dart release shipped with [resolutionMinFlutter]. Keep equal to the
  /// `environment.sdk` lower bound in pubspec.yaml.
  static const String resolutionMinDart = '3.13.3';

  /// The version floor error, one line of thirteen words (decision 0036).
  ///
  /// The words of this sentence are deliberate: the first letter of each word
  /// spells a phrase. Do not "fix" the grammar, do not split the line and do
  /// not reword it. Changing the wording means rebuilding the acrostic word by
  /// word and keeping thirteen words. [required] and [found] are the only
  /// variables.
  static String floorError({required String required, required String found}) =>
      'Flutter $required upgrade; cannot keep your old $found unsupported '
      'generation. Old output goes legacy, exit.';

  /// The floor error naming this build's floor and the version [found].
  static String floorFailure(String found) =>
      floorError(required: minFlutter, found: found);

  /// Whether [found] is at least [minimum], comparing dotted numbers.
  ///
  /// Missing trailing components count as zero, so `3.14` equals `3.14.0`.
  static bool atLeast(String found, String minimum) {
    final left = _numbers(found);
    final right = _numbers(minimum);
    final length = left.length > right.length ? left.length : right.length;
    for (var i = 0; i < length; i++) {
      final a = i < left.length ? left[i] : 0;
      final b = i < right.length ? right[i] : 0;
      if (a != b) {
        return a > b;
      }
    }
    return true;
  }

  /// The leading dotted number of a version string, for example `3.14.4` out
  /// of `3.14.4 (stable) (Mon Dec 21 2026) on "linux_x64"`.
  ///
  /// Returns [version] trimmed when no dotted number is found.
  static String numberIn(String version) {
    final match = RegExp(r'\d+\.\d+(?:\.\d+)?').firstMatch(version);
    return match?.group(0) ?? version.trim();
  }

  static List<int> _numbers(String version) =>
      numberIn(version)
          .split('.')
          .map((part) => int.tryParse(part) ?? 0)
          .toList(growable: false);
}
