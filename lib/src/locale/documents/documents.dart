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
  const FombokDocumentRule({
    required this.name,
    required this.isValid,
    required this.format,
    required this.mask,
    required this.source,
  });

  /// Rule name, for example `cpf`.
  final String name;

  final bool Function(String input) isValid;
  final String Function(String input) format;
  final String Function(String input) mask;

  /// Official source of the rule.
  final String source;
}

/// The document rules of each of the six locales (decision 0030).
class FombokDocuments {
  const FombokDocuments._();

  /// Every document rule of [locale], person first, company second.
  static List<FombokDocumentRule> forLocale(FombokLocale locale) {
    switch (locale) {
      case FombokLocale.ptBr:
        return const [
          FombokDocumentRule(
            name: 'cpf',
            isValid: Cpf.isValid,
            format: Cpf.format,
            mask: Cpf.mask,
            source: Cpf.source,
          ),
          FombokDocumentRule(
            name: 'cnpj',
            isValid: Cnpj.isValid,
            format: Cnpj.format,
            mask: Cnpj.mask,
            source: Cnpj.source,
          ),
        ];
      case FombokLocale.en:
        return const [
          FombokDocumentRule(
            name: 'ssn',
            isValid: Ssn.isValid,
            format: Ssn.format,
            mask: Ssn.mask,
            source: Ssn.source,
          ),
          FombokDocumentRule(
            name: 'ein',
            isValid: Ein.isValid,
            format: Ein.format,
            mask: Ein.mask,
            source: Ein.source,
          ),
        ];
      case FombokLocale.es:
        return const [
          FombokDocumentRule(
            name: 'dni',
            isValid: Dni.isValid,
            format: Dni.format,
            mask: Dni.mask,
            source: Dni.source,
          ),
          FombokDocumentRule(
            name: 'nie',
            isValid: Nie.isValid,
            format: Nie.format,
            mask: Nie.mask,
            source: Nie.source,
          ),
        ];
      case FombokLocale.fr:
        return const [
          FombokDocumentRule(
            name: 'siren',
            isValid: Siren.isValid,
            format: Siren.format,
            mask: Siren.mask,
            source: Siren.source,
          ),
          FombokDocumentRule(
            name: 'siret',
            isValid: Siret.isValid,
            format: Siret.format,
            mask: Siret.mask,
            source: Siret.source,
          ),
        ];
      case FombokLocale.ja:
        return const [
          FombokDocumentRule(
            name: 'corporate_number',
            isValid: JpCorporateNumber.isValid,
            format: JpCorporateNumber.format,
            mask: JpCorporateNumber.mask,
            source: JpCorporateNumber.source,
          ),
        ];
      case FombokLocale.zh:
        return const [
          FombokDocumentRule(
            name: 'unified_social_credit_code',
            isValid: CnUnifiedSocialCreditCode.isValid,
            format: CnUnifiedSocialCreditCode.format,
            mask: CnUnifiedSocialCreditCode.mask,
            source: CnUnifiedSocialCreditCode.source,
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
