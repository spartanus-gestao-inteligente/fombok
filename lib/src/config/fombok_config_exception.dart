/// A problem in `fombok.yaml` that stops generation with a readable message.
class FombokConfigException implements Exception {
  const FombokConfigException(this.message);

  final String message;

  @override
  String toString() => message;
}
