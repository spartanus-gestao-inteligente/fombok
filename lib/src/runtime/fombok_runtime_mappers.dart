/// Registers the shared Fombok mappers in the dart_mappable container.
library;

import 'package:fombok/src/date/fombok_dates.dart';
import 'package:fombok/src/money/money.dart';
import 'package:fombok/src/vendor/dart_mappable/dart_mappable.dart';

bool _fombokMoneyMapperRegistered = false;
bool _fombokDateMappersRegistered = false;

/// Registers the FombokMoney and date mappers once, so a model field of type
/// `FombokMoney`, `FombokLocalDate`, `FombokLocalDateTime` or `FombokOffsetDateTime`
/// reads and writes the Fombok wire form without touching the device zone
/// (decision 0042). The flags come from the `serializers` of the entry in
/// `fombok.yaml` and from the mapped field types.
void fombokRegisterRuntimeMappers({bool money = true, bool date = true}) {
  final container = MapperContainer.globals;
  if (money && !_fombokMoneyMapperRegistered) {
    _fombokMoneyMapperRegistered = true;
    container.use(const FombokMoneyMapper());
  }
  if (date && !_fombokDateMappersRegistered) {
    _fombokDateMappersRegistered = true;
    container.use(const FombokLocalDateMapper());
    container.use(const FombokLocalDateTimeMapper());
    container.use(const FombokOffsetDateTimeMapper());
  }
}
