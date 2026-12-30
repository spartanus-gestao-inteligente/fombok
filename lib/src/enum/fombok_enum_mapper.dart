/// Enum codec runtime (decisions 0008 and 0041).
///
/// The generated codec of every enum extends [FombokEnumMapper]. It writes the
/// member name as UPPER_SNAKE (`pendingPayment` becomes `PENDING_PAYMENT`),
/// reads case-insensitively and tolerantly (the Jackson title case `Active`
/// and the lower snake case `pending_payment` both parse), and falls back to
/// the `fombokUnknown` member when nothing matches, keeping the raw string so
/// a new back end value is never lost and never throws.
library;

import 'package:fombok/src/vendor/dart_mappable/dart_mappable.dart';

/// Converts a wire string to the canonical UPPER_SNAKE form used for lookup.
///
/// `Active`, `active`, `ACTIVE`, `pending_payment` and `pendingPayment` all
/// normalise to the same key, so the read tolerates the shapes a payload can
/// drift into without a per value override.
String fombokNormaliseWireName(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return '';
  }
  final withCamelBoundaries = trimmed.replaceAllMapped(
    RegExp(r'([a-z0-9])([A-Z])'),
    (match) => '${match.group(1)}_${match.group(2)}',
  );
  final words = withCamelBoundaries
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((word) => word.isNotEmpty);
  return words.map((word) => word.toUpperCase()).join('_');
}

/// Case and separator folded key used to match a wire value whatever case
/// it arrived in, so `aCtIvE`, `AcTiVe` and `ACTIVE` reach the same member
/// (decision 0041 requires a genuinely case insensitive read).
String _fombokFoldedWireName(String raw) => raw
    .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '')
    .toUpperCase();

/// The tolerant codec base of one generated enum.
///
/// One member of the enum is the unknown sentinel, named `fombokUnknown` by
/// convention (decision 0041). While an unmatched wire string was received,
/// the codec remembers it so encoding the sentinel returns the raw string
/// unchanged. The preserved raw is scoped to the last decoded payload: every
/// [decodeWire] starts a fresh payload scope, so a known value clears whatever
/// the previous payload left behind. The unknown member is one value per enum,
/// so the most recent raw string wins within a scope; [unknownRaw] exposes it
/// to callers that keep it explicitly.
abstract class FombokEnumMapper<T extends Enum> extends SimpleMapper<T> {
  FombokEnumMapper({
    required Map<String, T> members,
    required this.unknown,
    bool rememberUnknownRaw = true,
  }) : members = Map<String, T>.unmodifiable(members),
       rememberUnknownRaw = rememberUnknownRaw,
       _normalised = Map<String, T>.unmodifiable({
         for (final entry in members.entries)
           if (fombokNormaliseWireName(entry.key).isNotEmpty)
             fombokNormaliseWireName(entry.key): entry.value,
       }),
       _folded = Map<String, T>.unmodifiable({
         for (final entry in members.entries)
           if (_fombokFoldedWireName(entry.key).isNotEmpty)
             _fombokFoldedWireName(entry.key): entry.value,
       }),
       _byMember = Map<T, String>.unmodifiable({
         for (final entry in members.entries) entry.value: entry.key,
       });

  /// Exact wire string to member, including the override values of fombok.yaml.
  final Map<String, T> members;

  /// The member used when no wire string matches.
  final T unknown;

  /// Whether the raw string of an unmatched value is preserved.
  final bool rememberUnknownRaw;

  final Map<String, T> _normalised;
  final Map<String, T> _folded;
  final Map<T, String> _byMember;

  bool _hasRaw = false;
  String? _raw;

  /// The raw string last preserved for [unknown]. Null when decoding received
  /// a null payload, or before any unknown was seen.
  String? get unknownRaw => _hasRaw ? _raw : null;

  /// Whether [unknown] currently carries a preserved raw string.
  bool get hasPreservedRaw => _hasRaw;

  /// Reads [value] into a member.
  ///
  /// A null or empty payload returns [unknown] and preserves the payload as
  /// it arrived (null stays null, empty stays empty). A string that matches no
  /// member, exactly or after normalisation, also returns [unknown] with the
  /// raw string preserved.
  T decodeWire(Object? value) {
    // The preserved raw survives known values decoded after an unknown one in
    // the same payload (a list or a page), so the unknown member still
    // writes back the string it received. A new unknown replaces it and
    // resetUnknownRaw clears it explicitly.
    if (value == null) {
      _remember(null);
      return unknown;
    }
    if (value is String) {
      final exact = members[value] ?? members[value.trim()];
      if (exact != null) {
        return exact;
      }
      final normalised = _normalised[fombokNormaliseWireName(value)];
      if (normalised != null) {
        return normalised;
      }
      final folded = _folded[_fombokFoldedWireName(value)];
      if (folded != null) {
        return folded;
      }
      _remember(value);
      return unknown;
    }
    final text = value.toString();
    final normalised = _normalised[fombokNormaliseWireName(text)];
    if (normalised != null) {
      return normalised;
    }
    final folded = _folded[_fombokFoldedWireName(text)];
    if (folded != null) {
      return folded;
    }
    _remember(text);
    return unknown;
  }

  /// Writes [value] back to its wire string.
  ///
  /// The unknown sentinel returns the raw string preserved by the last
  /// [decodeWire], so the round trip stays lossless.
  String? encodeWire(T value) {
    if (value == unknown) {
      return _hasRaw ? _raw : null;
    }
    return _byMember[value];
  }

  /// Clears the preserved raw string.
  void resetUnknownRaw() {
    _hasRaw = false;
    _raw = null;
  }

  void _remember(String? raw) {
    if (!rememberUnknownRaw) {
      return;
    }
    _hasRaw = true;
    _raw = raw;
  }

  @override
  T decode(Object value) => decodeWire(value);

  @override
  Object? encode(T self) => encodeWire(self);
}
