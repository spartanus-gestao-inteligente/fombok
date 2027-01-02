import '../../vendor/phone_numbers_parser/src/iso_codes/iso_code.dart';
import '../../vendor/phone_numbers_parser/src/metadata/metadata_finder.dart';
import '../../vendor/phone_numbers_parser/src/metadata/models/phone_metadata.dart';
import '../../vendor/phone_numbers_parser/src/metadata/models/phone_metadata_formats.dart';

/// Formats a phone number while the user types, following the AsYouType
/// behavior of Google libphonenumber (decision 0032), over the metadata
/// pruned to the six regions of decision 0030.
///
/// The algorithm keeps the separators only up to the last typed digit: a
/// trailing space, dash or closing parenthesis never appears before the digit
/// that follows it. Incomplete numbers are formatted as far as the typed
/// digits allow, one digit at a time.
class FombokPhoneAsYouType {
  const FombokPhoneAsYouType._();

  /// Formats [input] for [isoCode] while the user types.
  ///
  /// Full width digits and plus are normalised; any other non-digit is
  /// dropped. A leading plus is kept for international input.
  static String format(String input, IsoCode isoCode) {
    final metadata = MetadataFinder.findMetadataForIsoCode(isoCode);
    final formats = MetadataFinder.findMetadataFormatsForIsoCode(isoCode);
    final raw = _clean(input);
    if (raw.isEmpty) {
      return '';
    }
    if (raw.startsWith('+')) {
      final digits = raw.substring(1);
      if (digits.startsWith(metadata.countryCode)) {
        final rest = digits.substring(metadata.countryCode.length);
        if (rest.isEmpty) {
          return '+${metadata.countryCode}';
        }
        final formatted = _formatDigits(
          rest,
          metadata,
          formats,
          international: true,
        );
        return '+${metadata.countryCode} $formatted';
      }
      return '+$digits';
    }
    return _formatNational(raw, metadata, formats);
  }

  static String _formatNational(
    String raw,
    PhoneMetadata metadata,
    PhoneMetadataFormats formats,
  ) {
    var digits = raw;
    final nationalPrefix = metadata.nationalPrefix;
    var strippedPrefix = '';
    if (nationalPrefix != null &&
        nationalPrefix.isNotEmpty &&
        digits.length > nationalPrefix.length &&
        digits.startsWith(nationalPrefix)) {
      strippedPrefix = nationalPrefix;
      digits = digits.substring(nationalPrefix.length);
    }
    final formatted = _formatDigits(
      digits,
      metadata,
      formats,
      international: false,
      allowNationalPrefix: raw.length >= 2,
    );
    if (strippedPrefix.isNotEmpty &&
        metadata.isoCode == IsoCode.US &&
        !formatted.startsWith(strippedPrefix)) {
      return '$strippedPrefix $formatted';
    }
    return formatted;
  }

  static String _formatDigits(
    String digits,
    PhoneMetadata metadata,
    PhoneMetadataFormats formats, {
    required bool international,
    bool allowNationalPrefix = true,
  }) {
    if (digits.isEmpty) {
      return '';
    }
    final rule = _pickFormat(digits, formats);
    if (rule == null) {
      return digits;
    }
    final lengths = _groupLengths(rule.pattern);
    if (lengths.isEmpty) {
      return digits;
    }
    var template = rule.format;
    if (international) {
      final intl = rule.intlFormat;
      if (intl != null && intl.isNotEmpty && intl != 'NA') {
        template = intl;
      }
    } else if (allowNationalPrefix) {
      // A single digit is too early to decide the national prefix: typing 6
      // in France becomes 06 as soon as the second digit confirms the format.
      template = _withNationalPrefix(
        formatRule: template,
        nationalPrefixRule: rule.nationalPrefixFormattingRule,
        nationalPrefix: metadata.nationalPrefix,
      );
    }
    return _render(digits, template, lengths);
  }

  /// Splits the digits into the groups of [lengths] as far as they exist.
  static String _render(String digits, String template, List<int> lengths) {
    final groups = <int, String>{};
    var cursor = 0;
    for (var i = 0; i < lengths.length && cursor < digits.length; i++) {
      final end = cursor + lengths[i] > digits.length
          ? digits.length
          : cursor + lengths[i];
      groups[i + 1] = digits.substring(cursor, end);
      cursor = end;
    }
    // Scan template as a sequence of literals and group references.
    final tokens = <_Token>[];
    var i = 0;
    while (i < template.length) {
      final char = template[i];
      if (char == r'$' && i + 1 < template.length) {
        final match = RegExp(r'\$(\d+)').matchAsPrefix(template, i);
        if (match != null) {
          tokens.add(_Token.group(int.parse(match.group(1)!)));
          i = match.end;
          continue;
        }
      }
      tokens.add(_Token.literal(char));
      i++;
    }
    // Determine, for every token, whether a later group has a digit.
    final hasLaterDigit = List<bool>.filled(tokens.length, false);
    var seenDigit = false;
    for (var index = tokens.length - 1; index >= 0; index--) {
      hasLaterDigit[index] = seenDigit;
      final token = tokens[index];
      if (!token.isLiteral) {
        final content = groups[token.group] ?? '';
        if (content.isNotEmpty) {
          seenDigit = true;
        }
      }
    }
    final buffer = StringBuffer();
    var consumed = 0;
    int? lastCompleteGroup;
    for (var index = 0; index < tokens.length; index++) {
      final token = tokens[index];
      if (!token.isLiteral) {
        final content = groups[token.group] ?? '';
        if (content.isEmpty) {
          continue;
        }
        buffer.write(content);
        consumed += content.length;
        final required = lengths[token.group - 1];
        if (content.length == required) {
          lastCompleteGroup = token.group;
        }
        continue;
      }
      // A literal is written when more digits follow it, or when it is the
      // closing parenthesis of a complete first group.
      final isClosingParen =
          token.literal == ')' &&
          lastCompleteGroup != null &&
          buffer.toString().contains('(');
      if (hasLaterDigit[index] || isClosingParen) {
        buffer.write(token.literal);
      }
    }
    if (consumed == 0) {
      return digits;
    }
    return buffer.toString();
  }

  static String _withNationalPrefix({
    required String formatRule,
    required String? nationalPrefixRule,
    required String? nationalPrefix,
  }) {
    if (nationalPrefixRule == null ||
        nationalPrefixRule.isEmpty ||
        nationalPrefixRule == 'NA') {
      return formatRule;
    }
    final firstGroup = RegExp(r'\$\d+').firstMatch(formatRule);
    if (firstGroup == null) {
      return formatRule;
    }
    final rule = nationalPrefixRule
        .replaceAll(r'$NP', nationalPrefix ?? '')
        .replaceAll(r'$FG', firstGroup.group(0)!);
    return formatRule.replaceRange(firstGroup.start, firstGroup.end, rule);
  }

  static PhoneMetadataFormat? _pickFormat(
    String digits,
    PhoneMetadataFormats formats,
  ) {
    PhoneMetadataFormat? best;
    var bestMatch = 0;
    int? bestTotal;
    for (final rule in formats) {
      final match = _leadingMatchLength(rule, digits);
      if (match <= 0) {
        continue;
      }
      final lengths = _groupLengths(rule.pattern);
      if (lengths.isEmpty) {
        continue;
      }
      final total = lengths.fold<int>(0, (sum, value) => sum + value);
      if (total < digits.length) {
        continue;
      }
      // The most specific leading pattern wins: 1[3-9] beats [1-9] for a
      // Chinese mobile number. On a tie the longest format wins once there
      // are at least two digits, so a mobile rule stays selected instead of
      // switching to a shorter fixed line rule mid typing.
      final moreSpecific = match > bestMatch;
      final prefixMode = digits.length <= 1;
      final sameSpecificity =
          match == bestMatch &&
          (bestTotal == null ||
              (prefixMode ? total < bestTotal : total > bestTotal));
      if (best == null || moreSpecific || sameSpecificity) {
        best = rule;
        bestMatch = match;
        bestTotal = total;
      }
    }
    return best;
  }

  /// How many leading digits the effective leading pattern of [rule] matches
  /// against [digits], or 0 when it does not match.
  ///
  /// The metadata carries the leading patterns from the shortest to the
  /// longest, and the last one is the one that applies to a full number, the
  /// same choice phone_numbers_parser makes. A rule with no leadingDigits
  /// constraint matches the whole input.
  static int _leadingMatchLength(PhoneMetadataFormat rule, String digits) {
    if (rule.leadingDigits.isEmpty) {
      return digits.length;
    }
    final pattern = rule.leadingDigits.last;
    try {
      final match = RegExp(pattern).matchAsPrefix(digits);
      return match?.end ?? 0;
    } on FormatException {
      return 0;
    }
  }

  static List<int> _groupLengths(String pattern) {
    final lengths = <int>[];
    final regex = RegExp(r'\(\\d(?:\{(\d+)(?:,(\d+))?\})?\)');
    for (final match in regex.allMatches(pattern)) {
      final min = match.group(1) == null ? 1 : int.parse(match.group(1)!);
      final max = match.group(2) == null ? min : int.parse(match.group(2)!);
      lengths.add(max);
    }
    return lengths;
  }

  static String _clean(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    // Convert full width digits and plus, keep a leading plus, drop the rest.
    final buffer = StringBuffer();
    for (var i = 0; i < trimmed.length; i++) {
      final char = trimmed[i];
      if (char == '+' || char == '\uFF0B') {
        if (buffer.isEmpty) {
          buffer.write('+');
        }
        continue;
      }
      final code = char.codeUnitAt(0);
      // Full width digits 0-9 (FF10-FF19).
      if (code >= 0xFF10 && code <= 0xFF19) {
        buffer.writeCharCode(code - 0xFF10 + 0x30);
        continue;
      }
      if (code >= 0x30 && code <= 0x39) {
        buffer.write(char);
      }
    }
    return buffer.toString();
  }
}

class _Token {
  const _Token.literal(this.literal) : group = -1;
  const _Token.group(this.group) : literal = '';

  final String literal;
  final int group;

  bool get isLiteral => group < 0;
}
