/// Prints how the Fombok date contracts read a payload, for the timezone
/// independence test of decision 0042.
///
/// This is not a test file: it is the small program the test runs in a child
/// process, once per timezone, because a Dart process fixes its device zone
/// when it starts. Comparing the answers of two child processes started with
/// different `TZ` values is what proves that a naive `LocalDateTime` is not
/// shifted by the device timezone.
///
/// It prints one JSON object on standard output, with the parsed components,
/// the ISO-8601 text of each contract and the offset the explicit device
/// conversion produces, which is the only place the device zone is allowed to
/// appear.
library;

import 'dart:convert';
import 'dart:io' show stdout;

import 'package:fombok/fombok.dart';

/// The payload every run of this probe reads, whatever the device zone.
const String naiveDateTimePayload = '2026-12-29T14:30:15';
const String localDatePayload = '2026-12-29';
const String offsetDateTimePayload = '2026-12-29T14:30:15-03:00';

void main() {
  final naive = FombokLocalDateTime.parse(naiveDateTimePayload);
  final date = FombokLocalDate.parse(localDatePayload);
  final offset = FombokOffsetDateTime.parse(offsetDateTimePayload);
  final device = naive.toDeviceDateTime();

  final answer = <String, Object?>{
    'timezone': DateTime.now().timeZoneName,
    'naiveComponents': <int>[
      naive.year,
      naive.month,
      naive.day,
      naive.hour,
      naive.minute,
      naive.second,
      naive.microsecond,
    ],
    'naiveIso': naive.toIso8601String(),
    'naiveDatePart': naive.date.toIso8601String(),
    'localDateIso': date.toIso8601String(),
    'localDateComponents': <int>[date.year, date.month, date.day],
    'offsetIso': offset.toIso8601String(),
    'offsetMinutes': offset.offset.inMinutes,
    'offsetLocalHour': offset.local.hour,
    'offsetUtc': offset.toUtcDateTime().toIso8601String(),
    'deviceOffsetMinutes': device.timeZoneOffset.inMinutes,
    'deviceIso': device.toIso8601String(),
    'mapperRoundTrip': const FombokLocalDateTimeMapper().encode(
      const FombokLocalDateTimeMapper().decode(naiveDateTimePayload),
    ),
  };
  stdout.write(jsonEncode(answer));
}
