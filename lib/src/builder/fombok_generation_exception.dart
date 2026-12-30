/// A generation error that names the file or class that caused it.
///
/// Silent failure is not allowed (decision 0044): every stop carries the
/// offending path and the likely cause.
class FombokGenerationException implements Exception {
  const FombokGenerationException(this.message);

  final String message;

  @override
  String toString() => message;
}
