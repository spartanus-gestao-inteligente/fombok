/// Fombok core entrypoint: pure Dart, no Flutter import (decision 0055).
///
/// Fombok is a library, not a framework (decision 0031): the data layer, the
/// type and mask annotations, the enum codec runtime, the money, date and page
/// types and the locale value objects live here, behind this entrypoint. The
/// Flutter surface lives in `package:fombok/ui.dart`.
///
/// This phase ships the version floor (decision 0054). The annotations, the
/// codec runtime and the value objects arrive in Phase 1 and later.
library;

export 'src/version/fombok_version_floor_exception.dart'
    show FombokVersionFloorException;
export 'src/version/fombok_versions.dart' show FombokVersions;
