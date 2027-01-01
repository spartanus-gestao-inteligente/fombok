part of 'fombok_text_field.dart';

/// Month names, weekday names and labels of the internal date calendar.
///
/// The table is Fombok owned and deterministic; it covers the six locales
/// plus the Chinese lunar variant `zh-chinese` (alias `zh-lunar`).
class _FombokCalendarSymbols {
  const _FombokCalendarSymbols({
    required this.tag,
    required this.months,
    required this.weekdays,
    required this.firstWeekday,
    required this.clearLabel,
    required this.previousLabel,
    required this.nextLabel,
    this.lunar = false,
  });

  final String tag;

  /// Twelve month names, January first.
  final List<String> months;

  /// Seven weekday names, Monday first.
  final List<String> weekdays;

  /// First day of the week, DateTime.monday (1) through Sunday (7).
  final int firstWeekday;

  final String clearLabel;
  final String previousLabel;
  final String nextLabel;

  /// Whether the grid carries the Chinese lunisolar labels.
  final bool lunar;

  String monthName(int month) => months[month - 1];

  String weekdayName(int weekday) => weekdays[weekday - 1];

  String formatMonthTitle(int year, int month) {
    switch (tag) {
      case 'pt-BR':
      case 'es':
      case 'fr':
      case 'en':
        return '${monthName(month)} $year';
      case 'ja':
        return '$year年${monthName(month)}';
      case 'zh':
      case 'zh-chinese':
        return '$year年${monthName(month)}';
    }
    return '${monthName(month)} $year';
  }

  String formatFullDate(int year, int month, int day) {
    switch (tag) {
      case 'pt-BR':
      case 'es':
        return '$day de ${monthName(month)} de $year';
      case 'en':
        return '${monthName(month)} $day, $year';
      case 'fr':
        return '$day ${monthName(month)} $year';
      case 'ja':
      case 'zh':
      case 'zh-chinese':
        return '$year年$month月$day日';
    }
    return '$day ${monthName(month)} $year';
  }

  String formatMonthSemantics(int year, int month) =>
      '${monthName(month)} $year';

  String get calendarLabel {
    switch (tag) {
      case 'en':
        return 'Calendar';
      case 'es':
        return 'Calendario';
      case 'fr':
        return 'Calendrier';
      case 'ja':
        return 'カレンダー';
      case 'zh':
      case 'zh-chinese':
        return '日历';
    }
    return 'Calendário';
  }
}

const _FombokCalendarSymbols _fombokSymbolsPtBr = _FombokCalendarSymbols(
  tag: 'pt-BR',
  months: [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ],
  weekdays: ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'],
  firstWeekday: DateTime.sunday,
  clearLabel: 'Limpar',
  previousLabel: 'Anterior',
  nextLabel: 'Próximo',
);

const _FombokCalendarSymbols _fombokSymbolsEn = _FombokCalendarSymbols(
  tag: 'en',
  months: [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ],
  weekdays: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
  firstWeekday: DateTime.sunday,
  clearLabel: 'Clear',
  previousLabel: 'Previous',
  nextLabel: 'Next',
);

const _FombokCalendarSymbols _fombokSymbolsEs = _FombokCalendarSymbols(
  tag: 'es',
  months: [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ],
  weekdays: ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'],
  firstWeekday: DateTime.monday,
  clearLabel: 'Limpiar',
  previousLabel: 'Anterior',
  nextLabel: 'Siguiente',
);

const _FombokCalendarSymbols _fombokSymbolsFr = _FombokCalendarSymbols(
  tag: 'fr',
  months: [
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
  ],
  weekdays: ['lun', 'mar', 'mer', 'jeu', 'ven', 'sam', 'dim'],
  firstWeekday: DateTime.monday,
  clearLabel: 'Effacer',
  previousLabel: 'Précédent',
  nextLabel: 'Suivant',
);

const _FombokCalendarSymbols _fombokSymbolsJa = _FombokCalendarSymbols(
  tag: 'ja',
  months: [
    '1月',
    '2月',
    '3月',
    '4月',
    '5月',
    '6月',
    '7月',
    '8月',
    '9月',
    '10月',
    '11月',
    '12月',
  ],
  weekdays: ['月', '火', '水', '木', '金', '土', '日'],
  firstWeekday: DateTime.sunday,
  clearLabel: 'クリア',
  previousLabel: '前へ',
  nextLabel: '次へ',
);

const _FombokCalendarSymbols _fombokSymbolsZh = _FombokCalendarSymbols(
  tag: 'zh',
  months: [
    '一月',
    '二月',
    '三月',
    '四月',
    '五月',
    '六月',
    '七月',
    '八月',
    '九月',
    '十月',
    '十一月',
    '十二月',
  ],
  weekdays: ['周一', '周二', '周三', '周四', '周五', '周六', '周日'],
  firstWeekday: DateTime.sunday,
  clearLabel: '清除',
  previousLabel: '上一个',
  nextLabel: '下一个',
);

const _FombokCalendarSymbols _fombokSymbolsZhChinese = _FombokCalendarSymbols(
  tag: 'zh-chinese',
  months: [
    '一月',
    '二月',
    '三月',
    '四月',
    '五月',
    '六月',
    '七月',
    '八月',
    '九月',
    '十月',
    '十一月',
    '十二月',
  ],
  weekdays: ['周一', '周二', '周三', '周四', '周五', '周六', '周日'],
  firstWeekday: DateTime.sunday,
  clearLabel: '清除',
  previousLabel: '上一个',
  nextLabel: '下一个',
  lunar: true,
);

/// Canonicalizes a calendar locale value, or returns null for an unknown tag.
String? _normaliseCalendarTagStrict(String raw) {
  final normalised = raw.trim().replaceAll('_', '-').toLowerCase();
  switch (normalised) {
    case 'pt':
    case 'pt-br':
      return 'pt-BR';
    case 'en':
    case 'en-us':
      return 'en';
    case 'es':
    case 'es-es':
      return 'es';
    case 'fr':
    case 'fr-fr':
      return 'fr';
    case 'ja':
    case 'ja-jp':
      return 'ja';
    case 'zh':
    case 'zh-cn':
    case 'zh-hans':
      return 'zh';
    case 'zh-chinese':
    case 'zh-lunar':
      return 'zh-chinese';
  }
  return null;
}

/// Canonicalizes a calendar locale value; unknown values fall back to pt-BR.
String _normaliseCalendarTag(String? raw) =>
    _normaliseCalendarTagStrict(raw ?? '') ?? 'pt-BR';

_FombokCalendarSymbols _fombokCalendarSymbolsFor(String? tag) {
  switch (_normaliseCalendarTag(tag)) {
    case 'en':
      return _fombokSymbolsEn;
    case 'es':
      return _fombokSymbolsEs;
    case 'fr':
      return _fombokSymbolsFr;
    case 'ja':
      return _fombokSymbolsJa;
    case 'zh':
      return _fombokSymbolsZh;
    case 'zh-chinese':
      return _fombokSymbolsZhChinese;
  }
  return _fombokSymbolsPtBr;
}
