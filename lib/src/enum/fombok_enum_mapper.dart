/// Enum codec runtime (decisions 0008, 0041 and 0065).
///
/// The generated codec of every enum writes the member name as UPPER_SNAKE
/// (`pendingPayment` becomes `PENDING_PAYMENT`), reads case-insensitively and
/// tolerantly (the Jackson title case `Active` and the lower snake case
/// `pending_payment` both parse), and protects an unknown back end value.
///
/// Two mappers cover the two shapes of decision 0065:
///
/// - [FombokEnumMapper] is the closed shape of decision 0041: the enum
///   declares a `fombokUnknown` member and an unmatched value falls back to
///   it while preserving the raw string.
/// - [FombokOpenEnumMapper] is the open shape for an enum marked
///   `@FombokEnum` without the member: an unmatched value decodes to null,
///   the raw string is still preserved for the `when` arm, and a non-nullable
///   field that receives the null gets a readable exception instead of an
///   opaque casting error.
///
/// Both mappers are the runtime contract behind the generated enum codec of
/// `@FombokEnum` (decisions 0041 and 0065): the generated mapper table lists
/// the member names (with any `fombok.yaml` override) and the generated
/// `when` uses [FombokEnumMapper.unknownRaw] or
/// [FombokOpenEnumMapper.unknownRaw] to hand the preserved raw string to the
/// `fombokUnknown` arm.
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
String _fombokFoldedWireName(String raw) =>
    raw.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '').toUpperCase();

/// Raised when an enum managed by `@FombokEnum` without the `fombokUnknown`
/// member receives an unknown wire value in a non-nullable field
/// (decision 0065).
class FombokUnknownEnumValueException implements Exception {
  /// Creates the exception for [raw] received while decoding [enumType].
  const FombokUnknownEnumValueException(this.enumType, this.raw);

  /// The enum type that was decoding the value.
  final Type enumType;

  /// The unmatched wire value.
  final Object? raw;

  /// Readable message naming the enum, the raw value and the two ways to
  /// accept it.
  @override
  String toString() =>
      "Fombok: unknown wire value '$raw' for enum $enumType. Use a nullable "
      'field for the enum or add the optional fombokUnknown member to the '
      'enum (decision 0065).';
}

/// The shared lookup table and raw string memory of both enum mappers.
class _FombokEnumCodecState<T extends Enum> {
  _FombokEnumCodecState({
    required Map<String, T> members,
    required this.unknown,
    required this.rememberUnknownRaw,
  }) : members = Map<String, T>.unmodifiable(members),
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

  final Map<String, T> members;
  final T? unknown;
  final bool rememberUnknownRaw;
  final Map<String, T> _normalised;
  final Map<String, T> _folded;
  final Map<T, String> _byMember;

  bool _hasRaw = false;
  String? _raw;

  String? get unknownRaw => _hasRaw ? _raw : null;
  bool get hasPreservedRaw => _hasRaw;

  /// Reads [value] into a member, or null when no member matches. It never
  /// remembers the raw string; the caller decides whether the value was
  /// matched or unknown.
  T? match(Object? value) {
    if (value == null) {
      return null;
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
      return _folded[_fombokFoldedWireName(value)];
    }
    final text = value.toString();
    final normalised = _normalised[fombokNormaliseWireName(text)];
    if (normalised != null) {
      return normalised;
    }
    return _folded[_fombokFoldedWireName(text)];
  }

  /// Remembers the raw string of an unknown value to preserve it for the
  /// `fombokUnknown` arm of `when` and for the round trip of the closed mode.
  void remember(String? raw) {
    if (!rememberUnknownRaw) {
      return;
    }
    _hasRaw = true;
    _raw = raw;
  }

  /// Raw text stored for a non-string value, matching the read of the codec.
  String rawTextOf(Object value) => value is String ? value : value.toString();

  String? encode(T value) {
    final unknownMember = unknown;
    if (unknownMember != null && value == unknownMember) {
      return _hasRaw ? _raw : null;
    }
    return _byMember[value];
  }

  void reset() {
    _hasRaw = false;
    _raw = null;
  }
}

/// The closed enum codec of decision 0041.
///
/// One member of the enum is the unknown sentinel, named `fombokUnknown` by
/// convention. While an unmatched wire string was received, the codec
/// remembers it so encoding the sentinel returns the raw string unchanged.
/// The preserved raw is scoped to the last decoded payload: every [decodeWire]
/// starts a fresh payload scope, so a known value clears whatever the previous
/// payload left behind. The unknown member is one value per enum, so the most
/// recent raw string wins within a scope; [unknownRaw] exposes it to callers
/// that keep it explicitly.
abstract class FombokEnumMapper<T extends Enum> extends SimpleMapper<T> {
  /// Creates the closed codec for [members] with the sentinel [unknown].
  ///
  /// [members] maps each exact wire string to its enum member. [unknown] is
  /// the sentinel member of the enum and [rememberUnknownRaw] keeps the raw
  /// string of an unmatched value for the round trip of `when`.
  FombokEnumMapper({
    required Map<String, T> members,
    required T unknown,
    bool rememberUnknownRaw = true,
  }) : _state = _FombokEnumCodecState<T>(
         members: members,
         unknown: unknown,
         rememberUnknownRaw: rememberUnknownRaw,
       );

  final _FombokEnumCodecState<T> _state;

  /// Exact wire string to member, including the override values of fombok.yaml.
  Map<String, T> get members => _state.members;

  /// The member used when no wire string matches.
  T get unknown => _state.unknown as T;

  /// Whether the raw string of an unmatched value is preserved.
  bool get rememberUnknownRaw => _state.rememberUnknownRaw;

  /// The raw string last preserved for [unknown]. Null when decoding received
  /// a null payload, or before any unknown was seen.
  String? get unknownRaw => _state.unknownRaw;

  /// Whether [unknown] currently carries a preserved raw string.
  bool get hasPreservedRaw => _state.hasPreservedRaw;

  /// Reads [value] into a member.
  ///
  /// A null or empty payload returns [unknown] and preserves the payload as
  /// it arrived (null stays null, empty stays empty). A string that matches no
  /// member, exactly or after normalisation, also returns [unknown] with the
  /// raw string preserved.
  T decodeWire(Object? value) {
    if (value == null) {
      _state.remember(null);
      return unknown;
    }
    final matched = _state.match(value);
    if (matched != null) {
      return matched;
    }
    _state.remember(_state.rawTextOf(value));
    return unknown;
  }

  /// Writes [value] back to its wire string.
  ///
  /// The unknown sentinel returns the raw string preserved by the last
  /// [decodeWire], so the round trip stays lossless.
  String? encodeWire(T value) => _state.encode(value);

  /// Clears the preserved raw string.
  void resetUnknownRaw() => _state.reset();

  /// Reads [value] through [decodeWire], the dart_mappable contract.
  @override
  T decode(Object value) => decodeWire(value);

  /// Writes [self] through [encodeWire], the dart_mappable contract.
  @override
  Object? encode(T self) => encodeWire(self);
}

/// The open enum codec of decision 0065, generated for an enum marked
/// `@FombokEnum` that does not declare the `fombokUnknown` member.
///
/// A known value decodes to its member whatever the case or separator shape.
/// An unmatched value decodes to null and its raw string is preserved in
/// [unknownRaw] so the generated `when` passes it to the `fombokUnknown`
/// arm. In a nullable field the value becomes null; in a non-nullable field
/// the mapper raises [FombokUnknownEnumValueException] with a readable
/// message instead of an opaque cast error.
abstract class FombokOpenEnumMapper<T extends Enum> extends MapperBase<T> {
  /// Creates the open codec for [members] without an unknown sentinel.
  ///
  /// [members] maps each exact wire string to its enum member.
  /// [rememberUnknownRaw] keeps the raw string of an unmatched value for the
  /// `fombokUnknown` arm of `when`.
  FombokOpenEnumMapper({
    required Map<String, T> members,
    bool rememberUnknownRaw = true,
  }) : _state = _FombokEnumCodecState<T>(
         members: members,
         unknown: null,
         rememberUnknownRaw: rememberUnknownRaw,
       );

  final _FombokEnumCodecState<T> _state;

  /// Exact wire string to member, including the override values of fombok.yaml.
  Map<String, T> get members => _state.members;

  /// Whether the raw string of an unmatched value is preserved.
  bool get rememberUnknownRaw => _state.rememberUnknownRaw;

  /// The raw string last preserved for an unmatched value. Null when decoding
  /// received a null payload, or before any unknown was seen.
  String? get unknownRaw => _state.unknownRaw;

  /// Whether an unmatched value currently carries a preserved raw string.
  bool get hasPreservedRaw => _state.hasPreservedRaw;

  /// Reads [value] into a member, or null when nothing matches.
  ///
  /// The unmatched raw string is preserved in [unknownRaw].
  T? decodeWire(Object? value) {
    if (value == null) {
      _state.remember(null);
      return null;
    }
    final matched = _state.match(value);
    if (matched != null) {
      return matched;
    }
    _state.remember(_state.rawTextOf(value));
    return null;
  }

  /// Writes a known member back to its wire string.
  String? encodeWire(T value) => _state.encode(value);

  /// Clears the preserved raw string.
  void resetUnknownRaw() => _state.reset();

  /// Decodes [value] for a field of static type [V].
  ///
  /// A nullable [V] receives null for an unmatched value. A non-nullable [V]
  /// receives a readable [FombokUnknownEnumValueException] naming the enum
  /// and the raw value, so the caller can choose between a nullable field and
  /// the `fombokUnknown` member (decision 0065).
  @override
  V decodeValue<V>(
    Object? value, [
    DecodingOptions? options,
    MapperContainer? container,
  ]) {
    if (value == null) {
      if (null is V) {
        return null as V;
      }
      throw MapperException.chain(
        MapperMethod.decode,
        '($T)',
        FombokUnknownEnumValueException(T, value),
      );
    }
    final matched = _state.match(value);
    if (matched != null) {
      return matched as V;
    }
    final raw = _state.rawTextOf(value);
    _state.remember(raw);
    if (null is V) {
      return null as V;
    }
    throw MapperException.chain(
      MapperMethod.decode,
      '($T)',
      FombokUnknownEnumValueException(T, raw),
    );
  }

  /// Encodes [value] through [encodeWire], the dart_mappable contract.
  @override
  Object? encoder(T value, EncodingContext context) => encodeWire(value);

  /// Compares two members by identity, the dart_mappable contract.
  @override
  bool equals(T value, T other, MappingContext context) => value == other;

  /// Hashes [value] with its own [Enum.hashCode], the dart_mappable
  /// contract.
  @override
  int hash(T value, MappingContext context) => value.hashCode;

  /// Writes [value] as its [Enum.toString] text, the dart_mappable contract.
  @override
  String stringify(T value, MappingContext context) => value.toString();
}
