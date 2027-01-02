/// Runtime map of the back-end message translations (decision 0094).
///
/// The generated translation library of `lib/fombok_generated/translations/`
/// registers its map through [registerAll]. `FombokTextField` calls
/// [translate] with the active Flutter locale language tag when the model
/// class carries `@Translations()` and the field shows a back-end message.
/// A message missing from the map falls back to the original English message,
/// and an empty map also returns the original message, so a project with
/// `generate.translations: false` keeps working unchanged.
library;

/// Global translation map of back-end messages.
abstract final class FombokTranslations {
  static Map<String, Map<String, String>> _translations =
      const <String, Map<String, String>>{};

  /// Registers [translations], keyed by language tag and English message.
  ///
  /// Languages already registered merge with the new entries; empty messages
  /// and blank translations are ignored. The map is stored with normalised
  /// lower-case language keys, so `pt-BR` and `pt_br` match the same block.
  static void registerAll(Map<String, Map<String, String>> translations) {
    if (translations.isEmpty) {
      return;
    }
    final merged = <String, Map<String, String>>{
      for (final entry in _translations.entries)
        entry.key: Map<String, String>.from(entry.value),
    };
    translations.forEach((language, messages) {
      final key = _tagKey(language);
      if (key.isEmpty) {
        return;
      }
      final values = merged.putIfAbsent(key, () => <String, String>{});
      messages.forEach((message, translation) {
        if (message.isEmpty || translation.trim().isEmpty) {
          return;
        }
        values[message] = translation;
      });
    });
    _translations = Map<String, Map<String, String>>.unmodifiable(
      <String, Map<String, String>>{
        for (final entry in merged.entries)
          entry.key: Map<String, String>.unmodifiable(entry.value),
      },
    );
  }

  /// Removes every registered translation. Intended for tests.
  static void clear() {
    _translations = const <String, Map<String, String>>{};
  }

  /// Whether no translation is registered.
  static bool get isEmpty => _translations.isEmpty;

  /// Normalises a Flutter locale tag to the tag used for lookup.
  ///
  /// `pt` and every `pt-*` tag map to `pt-BR`, `zh` and every `zh-*` tag map
  /// to `zh-Hans`, and `en`/`es` stay their base tags; other tags are kept in
  /// lower case with `-` separators.
  static String normalizeLanguageTag(String tag) {
    final raw = tag.trim().replaceAll('_', '-').toLowerCase();
    if (raw.isEmpty) {
      return '';
    }
    if (raw == 'pt' || raw.startsWith('pt-')) {
      return 'pt-BR';
    }
    if (raw == 'zh' || raw.startsWith('zh-')) {
      return 'zh-Hans';
    }
    if (raw == 'en' || raw.startsWith('en-')) {
      return 'en';
    }
    if (raw == 'es' || raw.startsWith('es-')) {
      return 'es';
    }
    return raw;
  }

  /// Translates [message] for [localeTag], falling back to [message] itself
  /// when the language block or the key is absent.
  ///
  /// A message with several lines joined by `\n` is translated line by line
  /// when the whole text is not a key, so a field with several back-end
  /// messages translates every one of them.
  static String translate(String message, {required String localeTag}) {
    if (message.isEmpty || _translations.isEmpty) {
      return message;
    }
    final direct = _lookup(message, localeTag);
    if (direct != null) {
      return direct;
    }
    if (!message.contains('\n')) {
      return message;
    }
    var translatedAny = false;
    final lines = message
        .split('\n')
        .map((line) {
          if (line.isEmpty) {
            return line;
          }
          final hit = _lookup(line, localeTag);
          if (hit == null) {
            return line;
          }
          translatedAny = true;
          return hit;
        })
        .join('\n');
    return translatedAny ? lines : message;
  }

  static String? _lookup(String message, String localeTag) {
    for (final key in _candidateKeys(localeTag)) {
      final value = _translations[key]?[message];
      if (value != null && value.trim().isNotEmpty) {
        return value;
      }
    }
    return null;
  }

  static List<String> _candidateKeys(String localeTag) {
    final raw = localeTag.trim().replaceAll('_', '-').toLowerCase();
    if (raw.isEmpty) {
      return const <String>[];
    }
    final keys = <String>[];
    void add(String value) {
      if (value.isNotEmpty && !keys.contains(value)) {
        keys.add(value);
      }
    }

    add(raw);
    add(_tagKey(raw));
    add(raw.split('-').first);
    return keys;
  }

  static String _tagKey(String tag) {
    final raw = tag.trim().replaceAll('_', '-').toLowerCase();
    if (raw.isEmpty) {
      return '';
    }
    if (raw == 'pt' || raw.startsWith('pt-')) {
      return 'pt-br';
    }
    if (raw == 'zh' || raw.startsWith('zh-')) {
      return 'zh-hans';
    }
    if (raw == 'en' || raw.startsWith('en-')) {
      return 'en';
    }
    if (raw == 'es' || raw.startsWith('es-')) {
      return 'es';
    }
    return raw;
  }
}
