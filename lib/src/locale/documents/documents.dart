import '../fombok_locale.dart';
import 'cn_unified_social_credit_code.dart';
import 'cnpj.dart';
import 'cpf.dart';
import 'dni.dart';
import 'ein.dart';
import 'jp_corporate_number.dart';
import 'nie.dart';
import 'siren.dart';
import 'siret.dart';
import 'ssn.dart';

export 'cn_unified_social_credit_code.dart';
export 'cnpj.dart';
export 'cpf.dart';
export 'dni.dart';
export 'ein.dart';
export 'jp_corporate_number.dart';
export 'nie.dart';
export 'siren.dart';
export 'siret.dart';
export 'ssn.dart';

/// One document rule exposed uniformly, so a form can bind a field to the
/// document of a locale without a switch (decisions 0030 and 0035).
class FombokDocumentRule {
  /// Creates a document rule with its functions and source.
  ///
  /// [name] is the short rule name, [isValid] checks the input, [format]
  /// writes the canonical display form, [mask] formats partial input while
  /// the user types and [source] cites the official rule.
  const FombokDocumentRule({
    required this.name,
    required this.isValid,
    required this.format,
    required this.mask,
    required this.source,
  });

  /// Rule name, for example `cpf`.
  final String name;

  /// Whether the given `input` is a valid document of this rule.
  final bool Function(String input) isValid;

  /// Formats a valid document `input` in its canonical display form.
  final String Function(String input) format;

  /// Formats partial `input` while the user types.
  final String Function(String input) mask;

  /// Official source of the rule.
  final String source;
}

/// The document rules of each of the six locales (decision 0030).
class FombokDocuments {
  const FombokDocuments._();

  /// Every document rule of [locale], person first, company second.
  ///
  /// The list has two rules where the locale has a person and a company
  /// document, and one rule for Japan and China.
  static List<FombokDocumentRule> forLocale(FombokLocale locale) {
    switch (locale) {
      case FombokLocale.ptBr:
        return const [
          FombokDocumentRule(
            name: 'cpf',
            isValid: FombokCpf.isValid,
            format: FombokCpf.format,
            mask: FombokCpf.mask,
            source: FombokCpf.source,
          ),
          FombokDocumentRule(
            name: 'cnpj',
            isValid: FombokCnpj.isValid,
            format: FombokCnpj.format,
            mask: FombokCnpj.mask,
            source: FombokCnpj.source,
          ),
        ];
      case FombokLocale.en:
        return const [
          FombokDocumentRule(
            name: 'ssn',
            isValid: FombokSsn.isValid,
            format: FombokSsn.format,
            mask: FombokSsn.mask,
            source: FombokSsn.source,
          ),
          FombokDocumentRule(
            name: 'ein',
            isValid: FombokEin.isValid,
            format: FombokEin.format,
            mask: FombokEin.mask,
            source: FombokEin.source,
          ),
        ];
      case FombokLocale.es:
        return const [
          FombokDocumentRule(
            name: 'dni',
            isValid: FombokDni.isValid,
            format: FombokDni.format,
            mask: FombokDni.mask,
            source: FombokDni.source,
          ),
          FombokDocumentRule(
            name: 'nie',
            isValid: FombokNie.isValid,
            format: FombokNie.format,
            mask: FombokNie.mask,
            source: FombokNie.source,
          ),
        ];
      case FombokLocale.fr:
        return const [
          FombokDocumentRule(
            name: 'siren',
            isValid: FombokSiren.isValid,
            format: FombokSiren.format,
            mask: FombokSiren.mask,
            source: FombokSiren.source,
          ),
          FombokDocumentRule(
            name: 'siret',
            isValid: FombokSiret.isValid,
            format: FombokSiret.format,
            mask: FombokSiret.mask,
            source: FombokSiret.source,
          ),
        ];
      case FombokLocale.ja:
        return const [
          FombokDocumentRule(
            name: 'corporate_number',
            isValid: FombokJpCorporateNumber.isValid,
            format: FombokJpCorporateNumber.format,
            mask: FombokJpCorporateNumber.mask,
            source: FombokJpCorporateNumber.source,
          ),
        ];
      case FombokLocale.zh:
        return const [
          FombokDocumentRule(
            name: 'unified_social_credit_code',
            isValid: FombokCnUnifiedSocialCreditCode.isValid,
            format: FombokCnUnifiedSocialCreditCode.format,
            mask: FombokCnUnifiedSocialCreditCode.mask,
            source: FombokCnUnifiedSocialCreditCode.source,
          ),
        ];
    }
  }

  /// The person document of [locale] (CPF, SSN, DNI, SIREN and the single
  /// company document where the locale has one only).
  static FombokDocumentRule personFor(FombokLocale locale) =>
      forLocale(locale).first;

  /// The company document of [locale], or the single document when the locale
  /// has one only (Japanese corporate number, Chinese unified social credit
  /// code).
  static FombokDocumentRule companyFor(FombokLocale locale) {
    final rules = forLocale(locale);
    return rules.length > 1 ? rules[1] : rules.first;
  }
}
