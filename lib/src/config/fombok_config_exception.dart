/// A problem in `fombok.yaml` that stops generation with a readable message.
class FombokConfigException implements Exception {
  /// Creates the exception with the readable [message].
  const FombokConfigException(this.message);

  /// Readable description of the configuration problem.
  final String message;

  /// Returns [message] unchanged.
  @override
  String toString() => message;
}
