/// The six locales covered by the value objects (decision 0030).
///
/// The set is closed: there is no plugin or registration surface, and anyone
/// who needs another locale adds it outside the package.
enum FombokLocale {
  /// Brazilian Portuguese, Brazil.
  ptBr('pt-BR', 'BR'),

  /// English, United States.
  en('en', 'US'),

  /// Spanish, Spain.
  es('es', 'ES'),

  /// French, France.
  fr('fr', 'FR'),

  /// Japanese, Japan.
  ja('ja', 'JP'),

  /// Chinese, China.
  zh('zh', 'CN');

  const FombokLocale(this.tag, this.countryCode);

  /// BCP 47 language tag, for example `pt-BR`.
  final String tag;

  /// ISO 3166-1 alpha-2 country code, used by the phone metadata and the
  /// national documents.
  final String countryCode;

  /// Finds the locale for a language tag, accepting the case variants and
  /// the bare language when it maps to one of the six (for example `pt` goes
  /// to `pt-BR`), or null when it is outside the closed set.
  static FombokLocale? tryParse(String tag) {
    final normalised = tag.trim().replaceAll('_', '-').toLowerCase();
    switch (normalised) {
      case 'pt':
      case 'pt-br':
        return FombokLocale.ptBr;
      case 'en':
      case 'en-us':
        return FombokLocale.en;
      case 'es':
      case 'es-es':
        return FombokLocale.es;
      case 'fr':
      case 'fr-fr':
        return FombokLocale.fr;
      case 'ja':
      case 'ja-jp':
        return FombokLocale.ja;
      case 'zh':
      case 'zh-cn':
      case 'zh-hans':
        return FombokLocale.zh;
    }
    return null;
  }
}
