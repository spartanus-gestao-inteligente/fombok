/// Stops generation when the running SDK is below the floor of decision 0054.
///
/// It carries the single line of decision 0036 and nothing else: no stack
/// trace, no resolver dump.
class FombokVersionFloorException implements Exception {
  /// Creates the exception whose whole text is [message].
  ///
  /// [message] is the single floor line of decision 0036, without stack
  /// trace or resolver dump.
  const FombokVersionFloorException(this.message);

  /// The single readable floor line shown to the user.
  final String message;

  /// Returns [message] unchanged.
  @override
  String toString() => message;
}
