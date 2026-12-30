/// Stops generation when the running SDK is below the floor of decision 0054.
///
/// It carries the single line of decision 0036 and nothing else: no stack
/// trace, no resolver dump.
class FombokVersionFloorException implements Exception {
  const FombokVersionFloorException(this.message);

  final String message;

  @override
  String toString() => message;
}
