/// Registers the shared Fombok mappers in the dart_mappable container.
library;

import 'package:fombok/src/date/fombok_dates.dart';
import 'package:fombok/src/money/money.dart';
import 'package:fombok/src/vendor/dart_mappable/dart_mappable.dart';

bool _fombokRuntimeMappersRegistered = false;

/// Registers the Money and date mappers once, so a model field of type
/// `Money`, `FombokLocalDate`, `FombokLocalDateTime` or `FombokOffsetDateTime`
/// reads and writes the Fombok wire form without touching the device zone
/// (decision 0042).
void fombokRegisterRuntimeMappers() {
  if (_fombokRuntimeMappersRegistered) {
    return;
  }
  _fombokRuntimeMappersRegistered = true;
  final container = MapperContainer.globals;
  container.use(const FombokMoneyMapper());
  container.use(const FombokLocalDateMapper());
  container.use(const FombokLocalDateTimeMapper());
  container.use(const FombokOffsetDateTimeMapper());
}
