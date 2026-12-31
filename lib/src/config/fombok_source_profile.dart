/// Which generated categories one enabled source file produces (decision
/// 0067).
///
/// Pure data: importing this file never pulls the analyzer, so the CLI and the
/// manifest reader of decision 0083 stay light.
library;

/// Which generated categories one enabled source file produces (decision
/// 0067).
class FombokSourceProfile {
  const FombokSourceProfile({
    this.hasModels = false,
    this.hasEnums = false,
    this.hasValidations = false,
    this.hasApi = false,
  });

  /// Whether the file declares a public class that receives a mapper.
  final bool hasModels;

  /// Whether the file declares a public enum that receives a codec.
  final bool hasEnums;

  /// Whether a public class carries annotated fields that receive field
  /// descriptors.
  final bool hasValidations;

  /// Whether the file declares a public `@FombokApi` client.
  final bool hasApi;

  /// Whether no category is produced.
  bool get isEmpty => !hasModels && !hasEnums && !hasValidations && !hasApi;
}
