part of 'fombok_text_field.dart';

const Color _fombokCalendarDefaultBackground = Color(0xFFF7F2E8);
const Color _fombokCalendarDefaultArrow = Color(0xFF4E1020);
const Color _fombokCalendarDefaultFont = Color(0xFF231318);

Color _fombokCalendarColor(int? value, Color fallback) =>
    value == null ? fallback : Color(value & 0xFFFFFFFF);

int _fombokFloorDiv(int value, int divisor) {
  final remainder = value % divisor;
  return (value - (remainder < 0 ? remainder + divisor : remainder)) ~/ divisor;
}

bool _fombokLeapYear(int year) =>
    (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;

int _fombokDaysInMonth(int year, int month) {
  if (month == 2) {
    return _fombokLeapYear(year) ? 29 : 28;
  }
  if (month == 4 || month == 6 || month == 9 || month == 11) {
    return 30;
  }
  return 31;
}

/// Weekday of a proleptic Gregorian date, 1 = Monday through 7 = Sunday.
int _fombokWeekdayOf(int year, int month, int day) {
  const offsets = [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4];
  var y = year;
  if (month < 3) {
    y -= 1;
  }
  final value =
      (y +
          _fombokFloorDiv(y, 4) -
          _fombokFloorDiv(y, 100) +
          _fombokFloorDiv(y, 400) +
          offsets[month - 1] +
          day) %
      7;
  return value == 0 ? 7 : value;
}

String _fombokIsoKey(int year, int month, int day) =>
    '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

enum _FombokCalendarViewMode { days, months, years }

class _FombokDateSelection {
  const _FombokDateSelection.selected(this.date) : cleared = false;

  const _FombokDateSelection.cleared() : date = null, cleared = true;

  final FombokLocalDate? date;
  final bool cleared;
}

/// Label returned by the internal Chinese lunar conversion module (decisions
/// 0085 and 0086).
class _FombokLunarLabel {
  const _FombokLunarLabel({required this.fullLabel, required this.cellLabel});

  final String fullLabel;
  final String cellLabel;
}

/// Converts a Gregorian date through the shared Chinese lunisolar module.
///
/// The table and the Gregorian <-> lunar conversion live in
/// `lib/src/date/fombok_chinese_lunar.dart` (owned by Draco). A date outside
/// 1900..2100 returns null and the calendar falls back to the Gregorian
/// Chinese labels of zh, as decision 0086 specifies.
_FombokLunarLabel? _fombokLunarLabelFor(int year, int month, int day) {
  final lunar = FombokChineseLunar.fromGregorian(year, month, day);
  if (lunar == null) {
    return null;
  }
  final monthName = FombokChineseLunar.monthName(
    lunar.month,
    leap: lunar.isLeapMonth,
  );
  final dayName = FombokChineseLunar.dayName(lunar.day);
  final yearName = FombokChineseLunar.yearName(lunar.year);
  return _FombokLunarLabel(
    fullLabel: '$yearName年$monthName$dayName',
    cellLabel: lunar.day == 1 ? monthName : dayName,
  );
}

/// Calendar settings resolved from the [FombokTextField] parameters and the
/// field descriptor (decision 0091).
class _FombokCalendarSettings {
  const _FombokCalendarSettings({
    required this.localeTag,
    required this.dateRange,
    required this.backgroundColor,
    required this.arrowColor,
    required this.fontColor,
    required this.markStyle,
    this.fontFamily,
  });

  final String localeTag;
  final FombokDateRange dateRange;
  final int? backgroundColor;
  final int? arrowColor;
  final int? fontColor;
  final String? fontFamily;
  final FombokCalendarMarkStyle markStyle;
}

/// Internal calendar dialog content; it is a behavior of the date field and
/// is not part of the exported Fombok API (decision 0085).
class _FombokDatePickerDialog extends StatelessWidget {
  const _FombokDatePickerDialog({
    required this.descriptor,
    required this.settings,
    this.initialDate,
  });

  final FombokFieldDescriptor descriptor;
  final _FombokCalendarSettings settings;
  final FombokLocalDate? initialDate;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = _fombokCalendarColor(
      settings.backgroundColor,
      _fombokCalendarDefaultBackground,
    );
    final arrowColor = _fombokCalendarColor(
      settings.arrowColor,
      _fombokCalendarDefaultArrow,
    );
    final fontColor = _fombokCalendarColor(
      settings.fontColor,
      _fombokCalendarDefaultFont,
    );
    final dialogContext = context;
    return Dialog(
      key: const ValueKey('fombok_calendar_dialog'),
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: _FombokGraphicCalendar(
          localeTag: settings.localeTag,
          dateRange: settings.dateRange,
          initialDate: initialDate,
          backgroundColor: backgroundColor,
          arrowColor: arrowColor,
          fontColor: fontColor,
          fontFamily: settings.fontFamily,
          markStyle: settings.markStyle,
          showClear: descriptor.optional,
          onSelected: (date) =>
              Navigator.of(dialogContext)
                  .pop(_FombokDateSelection.selected(date)),
          onClear: descriptor.optional
              ? () =>
                    Navigator.of(dialogContext)
                        .pop(const _FombokDateSelection.cleared())
              : null,
        ),
      ),
    );
  }
}

Future<_FombokDateSelection?> _fombokShowDatePicker(
  BuildContext context, {
  required FombokFieldDescriptor descriptor,
  required _FombokCalendarSettings settings,
  FombokLocalDate? initialDate,
}) {
  return showDialog<_FombokDateSelection>(
    context: context,
    builder: (_) => _FombokDatePickerDialog(
      descriptor: descriptor,
      settings: settings,
      initialDate: initialDate,
    ),
  );
}

class _FombokGraphicCalendar extends StatefulWidget {
  const _FombokGraphicCalendar({
    required this.localeTag,
    required this.dateRange,
    required this.backgroundColor,
    required this.arrowColor,
    required this.fontColor,
    required this.onSelected,
    this.markStyle = FombokCalendarMarkStyle.defaultStyle,
    this.fontFamily,
    this.onClear,
    this.initialDate,
    this.showClear = false,
  });

  final String localeTag;
  final FombokDateRange dateRange;
  final Color backgroundColor;
  final Color arrowColor;
  final Color fontColor;
  final String? fontFamily;
  final FombokCalendarMarkStyle markStyle;
  final ValueChanged<FombokLocalDate> onSelected;
  final VoidCallback? onClear;
  final FombokLocalDate? initialDate;
  final bool showClear;

  @override
  State<_FombokGraphicCalendar> createState() => _FombokGraphicCalendarState();
}

class _FombokGraphicCalendarState extends State<_FombokGraphicCalendar> {
  late _FombokCalendarSymbols _symbols;
  late int _viewYear;
  late int _viewMonth;
  late int _yearPageStart;
  _FombokCalendarViewMode _mode = _FombokCalendarViewMode.days;
  late final FocusNode _monthHeaderFocus = FocusNode(
    debugLabel: 'fombok_calendar_month_header',
  );
  late final FocusNode _yearHeaderFocus = FocusNode(
    debugLabel: 'fombok_calendar_year_header',
  );
  late final FocusNode _selectedMonthFocus = FocusNode(
    debugLabel: 'fombok_calendar_selected_month',
  );
  late final FocusNode _selectedYearFocus = FocusNode(
    debugLabel: 'fombok_calendar_selected_year',
  );

  @override
  void initState() {
    super.initState();
    _symbols = _fombokCalendarSymbolsFor(widget.localeTag);
    final initial = widget.initialDate;
    if (initial == null) {
      final now = DateTime.now();
      _viewYear = now.year;
      _viewMonth = now.month;
    } else {
      _viewYear = initial.year;
      _viewMonth = initial.month;
    }
    _yearPageStart = _clampedPageStart(_viewYear);
    HardwareKeyboard.instance.addHandler(_handleHardwareKey);
    FocusManager.instance.addEarlyKeyEventHandler(_handleEarlyKey);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _monthHeaderFocus.requestFocus();
      }
    });
  }

  bool _closing = false;

  /// Closes the dialog once even when Escape arrives through the global
  /// keyboard handler and the focus system would also route it to the
  /// default DismissIntent (W-03 and W-04).
  void _closeWithEscape() {
    if (_closing || !mounted) {
      return;
    }
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      return;
    }
    _closing = true;
    Navigator.of(context).pop();
  }

  /// Closes the calendar on Escape through the global keyboard handlers, so
  /// the key reaches the dialog even when the DOM focus is on a Web semantics
  /// node instead of a Flutter focus node (W-03).
  bool _handleHardwareKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return false;
    }
    if (!mounted || _closing) {
      return false;
    }
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      return false;
    }
    _closeWithEscape();
    return true;
  }

  /// Early focus handler that consumes Escape before the focus tree, so the
  /// default DismissIntent cannot pop the route below after the dialog closed
  /// (W-04).
  KeyEventResult _handleEarlyKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    if (_closing) {
      return KeyEventResult.handled;
    }
    if (!mounted) {
      return KeyEventResult.ignored;
    }
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      return KeyEventResult.ignored;
    }
    _closeWithEscape();
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_handleEarlyKey);
    HardwareKeyboard.instance.removeHandler(_handleHardwareKey);
    _monthHeaderFocus.dispose();
    _yearHeaderFocus.dispose();
    _selectedMonthFocus.dispose();
    _selectedYearFocus.dispose();
    super.dispose();
  }

  int _yearPageStartFor(int year) => _fombokFloorDiv(year, 12) * 12;

  int get _minPageStart =>
      _yearPageStartFor(widget.dateRange.selectableMinYear);

  int get _maxPageStart =>
      _yearPageStartFor(widget.dateRange.selectableMaxYear);

  int _clampedPageStart(int year) {
    final start = _yearPageStartFor(year);
    if (start < _minPageStart) {
      return _minPageStart;
    }
    if (start > _maxPageStart) {
      return _maxPageStart;
    }
    return start;
  }

  bool _selectable(int year, int month, int day) =>
      widget.dateRange.canSelectDate(year, month, day);

  bool get _canPrevious {
    switch (_mode) {
      case _FombokCalendarViewMode.days:
        return !(_viewYear == widget.dateRange.selectableMinYear &&
            _viewMonth == 1);
      case _FombokCalendarViewMode.months:
        return _viewYear > widget.dateRange.selectableMinYear;
      case _FombokCalendarViewMode.years:
        return _yearPageStart > _minPageStart;
    }
  }

  bool get _canNext {
    switch (_mode) {
      case _FombokCalendarViewMode.days:
        return !(_viewYear == widget.dateRange.selectableMaxYear &&
            _viewMonth == 12);
      case _FombokCalendarViewMode.months:
        return _viewYear < widget.dateRange.selectableMaxYear;
      case _FombokCalendarViewMode.years:
        return _yearPageStart < _maxPageStart;
    }
  }

  void _previous() {
    if (!_canPrevious) {
      return;
    }
    setState(() {
      switch (_mode) {
        case _FombokCalendarViewMode.days:
          _viewMonth -= 1;
          if (_viewMonth < 1) {
            _viewMonth = 12;
            _viewYear -= 1;
          }
        case _FombokCalendarViewMode.months:
          _viewYear -= 1;
        case _FombokCalendarViewMode.years:
          _yearPageStart -= 12;
      }
    });
  }

  void _next() {
    if (!_canNext) {
      return;
    }
    setState(() {
      switch (_mode) {
        case _FombokCalendarViewMode.days:
          _viewMonth += 1;
          if (_viewMonth > 12) {
            _viewMonth = 1;
            _viewYear += 1;
          }
        case _FombokCalendarViewMode.months:
          _viewYear += 1;
        case _FombokCalendarViewMode.years:
          _yearPageStart += 12;
      }
    });
  }

  void _focusAfterFrame(FocusNode node) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        node.requestFocus();
      }
    });
  }

  void _openMonths() {
    if (_mode != _FombokCalendarViewMode.days) {
      return;
    }
    setState(() => _mode = _FombokCalendarViewMode.months);
    _focusAfterFrame(_selectedMonthFocus);
  }

  void _openYears() {
    if (_mode == _FombokCalendarViewMode.years) {
      return;
    }
    setState(() {
      _yearPageStart = _clampedPageStart(_viewYear);
      _mode = _FombokCalendarViewMode.years;
    });
    _focusAfterFrame(_selectedYearFocus);
  }

  void _chooseMonth(int month) {
    setState(() {
      _viewMonth = month;
      _mode = _FombokCalendarViewMode.days;
    });
    _focusAfterFrame(_monthHeaderFocus);
  }

  void _chooseYear(int year) {
    setState(() {
      _viewYear = year;
      _mode = _FombokCalendarViewMode.days;
    });
    _focusAfterFrame(_monthHeaderFocus);
  }

  void _selectDay(int year, int month, int day) {
    final date = FombokLocalDate(year: year, month: month, day: day);
    widget.onSelected(date);
  }

  String? _lunarHeaderLabel() {
    final initial = widget.initialDate;
    int year;
    int month;
    int day;
    if (initial != null &&
        initial.year == _viewYear &&
        initial.month == _viewMonth) {
      year = initial.year;
      month = initial.month;
      day = initial.day;
    } else {
      year = _viewYear;
      month = _viewMonth;
      day = 1;
    }
    final lunar = _fombokLunarLabelFor(year, month, day);
    return lunar == null ? null : '农历 ${lunar.fullLabel}';
  }

  TextStyle _textStyle({
    double fontSize = 14,
    FontWeight? fontWeight,
    Color? color,
  }) => TextStyle(
    color: color ?? widget.fontColor,
    fontSize: fontSize,
    fontWeight: fontWeight,
    fontFamily: widget.fontFamily,
  );

  Widget _headerArrow({
    required Key key,
    required bool pointsRight,
    required String label,
    required VoidCallback? onPressed,
  }) {
    final keyValue = (key as ValueKey<String>).value;
    final style = widget.markStyle;
    return IconButton(
      key: key,
      tooltip: label,
      color: widget.arrowColor,
      disabledColor: widget.arrowColor.withAlpha(70),
      focusColor: Colors.transparent,
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      splashColor: Colors.transparent,
      style: IconButton.styleFrom(overlayColor: Colors.transparent),
      onPressed: onPressed,
      icon: Builder(
        builder: (context) {
          final color = IconTheme.of(context).color ?? widget.arrowColor;
          return CustomPaint(
            key: ValueKey(
              '${keyValue}_${style.wireName}_${pointsRight ? 'right' : 'left'}',
            ),
            size: const Size.square(24),
            painter: _FombokCalendarArrowPainter(
              style: style,
              pointsRight: pointsRight,
              color: color,
            ),
          );
        },
      ),
    );
  }

  Widget _headerButton({
    required Key key,
    required FocusNode focusNode,
    required VoidCallback onTap,
    required EdgeInsets padding,
    required String text,
  }) {
    return ListenableBuilder(
      listenable: focusNode,
      builder: (context, _) {
        final focused = focusNode.hasFocus;
        return InkWell(
          key: key,
          focusNode: focusNode,
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          overlayColor: const WidgetStatePropertyAll<Color?>(
            Colors.transparent,
          ),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: focused
                ? BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: widget.arrowColor, width: 1.5),
                    ),
                  )
                : const BoxDecoration(),
            child: Padding(
              padding: padding,
              child: Text(
                text,
                style: _textStyle(fontSize: 17, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final Widget title;
    switch (_mode) {
      case _FombokCalendarViewMode.days:
        title = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _headerButton(
              key: const ValueKey('fombok_calendar_month'),
              focusNode: _monthHeaderFocus,
              onTap: _openMonths,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              text: _symbols.monthName(_viewMonth),
            ),
            const SizedBox(width: 2),
            _headerButton(
              key: const ValueKey('fombok_calendar_year'),
              focusNode: _yearHeaderFocus,
              onTap: _openYears,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              text: '$_viewYear',
            ),
          ],
        );
      case _FombokCalendarViewMode.months:
        title = _headerButton(
          key: const ValueKey('fombok_calendar_year'),
          focusNode: _yearHeaderFocus,
          onTap: _openYears,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          text: '$_viewYear',
        );
      case _FombokCalendarViewMode.years:
        title = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Text(
            '$_yearPageStart - ${_yearPageStart + 11}',
            style: _textStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        );
    }
    return Row(
      children: [
        _headerArrow(
          key: const ValueKey('fombok_calendar_previous'),
          pointsRight: rtl,
          label: _symbols.previousLabel,
          onPressed: _canPrevious ? _previous : null,
        ),
        Expanded(
          child: Semantics(
            header: true,
            label: _calendarSemanticsLabel(),
            child: Center(child: title),
          ),
        ),
        _headerArrow(
          key: const ValueKey('fombok_calendar_next'),
          pointsRight: !rtl,
          label: _symbols.nextLabel,
          onPressed: _canNext ? _next : null,
        ),
      ],
    );
  }

  String _calendarSemanticsLabel() {
    if (_symbols.lunar) {
      final lunar = _lunarHeaderLabel();
      if (lunar != null) {
        return '${_symbols.calendarLabel}, ${_symbols.formatMonthTitle(_viewYear, _viewMonth)}, $lunar';
      }
    }
    if (_mode == _FombokCalendarViewMode.days) {
      return '${_symbols.calendarLabel}, ${_symbols.formatMonthTitle(_viewYear, _viewMonth)}';
    }
    if (_mode == _FombokCalendarViewMode.months) {
      return '${_symbols.calendarLabel}, $_viewYear';
    }
    return '${_symbols.calendarLabel}, $_yearPageStart - ${_yearPageStart + 11}';
  }

  Widget _buildDayCell(int year, int month, int day, bool inMonth) {
    if (!inMonth) {
      return const SizedBox.shrink();
    }
    final selectable = _selectable(year, month, day);
    final selected =
        widget.initialDate != null &&
        widget.initialDate!.year == year &&
        widget.initialDate!.month == month &&
        widget.initialDate!.day == day;
    final color = selectable
        ? widget.fontColor
        : widget.fontColor.withAlpha(70);
    final lunar = _symbols.lunar
        ? _fombokLunarLabelFor(year, month, day)
        : null;
    final semantics = lunar == null
        ? _symbols.formatFullDate(year, month, day)
        : '${_symbols.formatFullDate(year, month, day)}, 农历 ${lunar.fullLabel}';
    final content = lunar == null
        ? Text('$day', style: _textStyle(fontSize: 14, color: color))
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$day', style: _textStyle(fontSize: 12, color: color)),
              Text(
                lunar.cellLabel,
                style: _textStyle(fontSize: 8, color: color),
              ),
            ],
          );
    final cell = selected
        ? Center(
            child: CustomPaint(
              key: ValueKey(
                'fombok_calendar_day_mark_${widget.markStyle.wireName}_${_fombokIsoKey(year, month, day)}',
              ),
              size: const Size.square(36),
              painter: _FombokSelectionMarkPainter(
                style: widget.markStyle,
                color: widget.arrowColor,
                day: true,
              ),
              child: SizedBox(
                width: 36,
                height: 36,
                child: Center(child: content),
              ),
            ),
          )
        : Center(child: content);
    return Semantics(
      button: true,
      enabled: selectable,
      selected: selected,
      label: semantics,
      child: InkWell(
        key: ValueKey('fombok_calendar_day_${_fombokIsoKey(year, month, day)}'),
        canRequestFocus: selectable,
        onTap: selectable ? () => _selectDay(year, month, day) : null,
        borderRadius: BorderRadius.circular(20),
        overlayColor: const WidgetStatePropertyAll<Color?>(Colors.transparent),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        child: ExcludeSemantics(child: cell),
      ),
    );
  }

  double _measureTextWidth(String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    return painter.width;
  }

  Widget _markContent({
    required Key markKey,
    required bool selected,
    required String text,
    required TextStyle style,
    required bool year,
  }) {
    final child = Text(text, style: style);
    if (!selected) {
      return Center(child: child);
    }
    final double width;
    final double height;
    final textWidth = _measureTextWidth(text, style);
    switch (widget.markStyle) {
      case FombokCalendarMarkStyle.sharp:
        height = 30;
        final baseHalf = year ? 30.0 : 23.0;
        final neededHalf = textWidth / 1.2 + 6;
        width = 2 * (neededHalf > baseHalf ? neededHalf : baseHalf);
      case FombokCalendarMarkStyle.ring:
      case FombokCalendarMarkStyle.double:
      case FombokCalendarMarkStyle.bold:
        height = 30;
        final needed = textWidth + 18;
        width = needed > 62 ? needed : 62;
    }
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: CustomPaint(
          key: markKey,
          size: Size(width, height),
          painter: _FombokSelectionMarkPainter(
            style: widget.markStyle,
            color: widget.arrowColor,
            day: false,
          ),
          child: SizedBox(
            width: width,
            height: height,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }

  Widget _buildDayGrid() {
    final firstWeekday = _fombokWeekdayOf(_viewYear, _viewMonth, 1);
    final offset = (firstWeekday - _symbols.firstWeekday + 7) % 7;
    final days = _fombokDaysInMonth(_viewYear, _viewMonth);
    final weekdays = <Widget>[
      for (var i = 0; i < 7; i++)
        Expanded(
          child: Center(
            child: Text(
              _symbols.weekdayName(((_symbols.firstWeekday - 1 + i) % 7) + 1),
              style: _textStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ),
    ];
    return Column(
      key: const ValueKey('fombok_calendar_day_grid'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(children: weekdays),
        const SizedBox(height: 4),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisExtent: 44,
          ),
          itemCount: 42,
          itemBuilder: (context, index) {
            final day = index - offset + 1;
            return _buildDayCell(
              _viewYear,
              _viewMonth,
              day,
              day >= 1 && day <= days,
            );
          },
        ),
      ],
    );
  }

  Widget _buildMonthGrid() {
    return GridView.builder(
      key: const ValueKey('fombok_calendar_month_grid'),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisExtent: 44,
      ),
      itemCount: 12,
      itemBuilder: (context, index) {
        final month = index + 1;
        final enabled =
            _viewYear >= widget.dateRange.minYear &&
            _viewYear <= widget.dateRange.maxYear &&
            widget.dateRange.canSelectYear(_viewYear);
        final selected = month == _viewMonth;
        final color = enabled
            ? widget.fontColor
            : widget.fontColor.withAlpha(70);
        final label = _symbols.monthName(month);
        final textStyle = _textStyle(fontSize: 13, color: color);
        return Semantics(
          button: true,
          enabled: enabled,
          selected: selected,
          label: _symbols.formatMonthSemantics(_viewYear, month),
          child: InkWell(
            key: ValueKey('fombok_calendar_month_$month'),
            focusNode: selected ? _selectedMonthFocus : null,
            canRequestFocus: enabled,
            onTap: enabled ? () => _chooseMonth(month) : null,
            overlayColor: const WidgetStatePropertyAll<Color?>(
              Colors.transparent,
            ),
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            child: ExcludeSemantics(
              child: _markContent(
                markKey: ValueKey(
                  'fombok_calendar_month_mark_${widget.markStyle.wireName}_$month',
                ),
                selected: selected,
                text: label,
                style: textStyle,
                year: false,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildYearGrid() {
    return GridView.builder(
      key: const ValueKey('fombok_calendar_year_grid'),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisExtent: 44,
      ),
      itemCount: 12,
      itemBuilder: (context, index) {
        final year = _yearPageStart + index;
        final enabled =
            widget.dateRange.canSelectYear(year) &&
            year >= widget.dateRange.minYear &&
            year <= widget.dateRange.maxYear;
        final selected = year == _viewYear;
        final color = enabled
            ? widget.fontColor
            : widget.fontColor.withAlpha(70);
        final textStyle = _textStyle(fontSize: 13, color: color);
        return Semantics(
          button: true,
          enabled: enabled,
          selected: selected,
          label: '$year',
          child: InkWell(
            key: ValueKey('fombok_calendar_year_$year'),
            focusNode: selected ? _selectedYearFocus : null,
            canRequestFocus: enabled,
            onTap: enabled ? () => _chooseYear(year) : null,
            overlayColor: const WidgetStatePropertyAll<Color?>(
              Colors.transparent,
            ),
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            child: ExcludeSemantics(
              child: _markContent(
                markKey: ValueKey(
                  'fombok_calendar_year_mark_${widget.markStyle.wireName}_$year',
                ),
                selected: selected,
                text: '$year',
                style: textStyle,
                year: true,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final lunarHeader = _symbols.lunar ? _lunarHeaderLabel() : null;
    return FocusTraversalGroup(
      child: Material(
        key: const ValueKey('fombok_calendar_surface'),
        color: widget.backgroundColor,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(context),
              if (lunarHeader != null)
                Padding(
                  key: const ValueKey('fombok_calendar_lunar_label'),
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(lunarHeader, style: _textStyle(fontSize: 12)),
                ),
              const SizedBox(height: 4),
              switch (_mode) {
                _FombokCalendarViewMode.days => _buildDayGrid(),
                _FombokCalendarViewMode.months => _buildMonthGrid(),
                _FombokCalendarViewMode.years => _buildYearGrid(),
              },
              if (widget.showClear && widget.onClear != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: const ValueKey('fombok_calendar_clear'),
                    onPressed: widget.onClear,
                    style: TextButton.styleFrom(
                      foregroundColor: widget.fontColor,
                    ),
                    child: Text(
                      _symbols.clearLabel,
                      style: _textStyle(fontSize: 14),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paints the internal calendar navigation arrows from the Thomas SVG set
/// (decisions 0088 and 0089) in a 24 x 24 box. The left arrow is the exact horizontal
/// mirror of the right arrow.
class _FombokCalendarArrowPainter extends CustomPainter {
  const _FombokCalendarArrowPainter({
    required this.style,
    required this.pointsRight,
    required this.color,
  });

  final FombokCalendarMarkStyle style;
  final bool pointsRight;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    if (scale <= 0) {
      return;
    }
    canvas.save();
    canvas.scale(scale, scale);
    if (!pointsRight) {
      canvas.translate(24, 0);
      canvas.scale(-1, 1);
    }
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (style) {
      case FombokCalendarMarkStyle.ring:
        canvas.drawCircle(const Offset(12, 12), 8.8, stroke..strokeWidth = 1.2);
        final chevron = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 1.35;
        canvas.drawPath(
          Path()
            ..moveTo(7.9, 8)
            ..lineTo(11.9, 12)
            ..lineTo(7.9, 16),
          chevron,
        );
        canvas.drawPath(
          Path()
            ..moveTo(12.1, 8)
            ..lineTo(16.1, 12)
            ..lineTo(12.1, 16),
          chevron,
        );
      case FombokCalendarMarkStyle.bold:
        canvas.drawPath(
          Path()
            ..moveTo(9.6, 6.4)
            ..lineTo(15, 12)
            ..lineTo(9.6, 17.6),
          stroke..strokeWidth = 3.4,
        );
      case FombokCalendarMarkStyle.sharp:
        final path = Path()
          ..moveTo(7.4, 6)
          ..lineTo(17.2, 12)
          ..lineTo(7.4, 18)
          ..close();
        canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.fill,
        );
        canvas.drawPath(path, stroke..strokeWidth = 2);
      case FombokCalendarMarkStyle.double:
        final paint = stroke..strokeWidth = 1.8;
        canvas.drawPath(
          Path()
            ..moveTo(6.2, 5.75)
            ..lineTo(12.45, 12)
            ..lineTo(6.2, 18.25),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(11.6, 5.75)
            ..lineTo(17.85, 12)
            ..lineTo(11.6, 18.25),
          paint,
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FombokCalendarArrowPainter oldDelegate) =>
      oldDelegate.style != style ||
      oldDelegate.pointsRight != pointsRight ||
      oldDelegate.color != color;
}

/// Paints the selected day, month and year contours of the four mark styles
/// from the Thomas v4 sheet (decision 0089). Outlines only, no fill.
class _FombokSelectionMarkPainter extends CustomPainter {
  const _FombokSelectionMarkPainter({
    required this.style,
    required this.color,
    required this.day,
  });

  final FombokCalendarMarkStyle style;
  final Color color;
  final bool day;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (day) {
      final center = Offset(size.width / 2, size.height / 2);
      final k = size.shortestSide / 36;
      switch (style) {
        case FombokCalendarMarkStyle.ring:
          canvas.drawCircle(center, 16.5 * k, stroke..strokeWidth = 1.2 * k);
        case FombokCalendarMarkStyle.double:
          final paint = stroke..strokeWidth = 2 * k;
          canvas.drawCircle(center, 17 * k, paint);
          canvas.drawCircle(center, 12.2 * k, paint);
        case FombokCalendarMarkStyle.bold:
          canvas.drawCircle(center, 15 * k, stroke..strokeWidth = 3 * k);
        case FombokCalendarMarkStyle.sharp:
          final path = Path()
            ..moveTo(center.dx, center.dy - 17 * k)
            ..lineTo(center.dx + 17 * k, center.dy)
            ..lineTo(center.dx, center.dy + 17 * k)
            ..lineTo(center.dx - 17 * k, center.dy)
            ..close();
          canvas.drawPath(path, stroke..strokeWidth = 2.2 * k);
      }
      return;
    }
    final w = size.width;
    final h = size.height;
    final k = h / 30;
    switch (style) {
      case FombokCalendarMarkStyle.ring:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0.9 * k, 0.9 * k, w - 1.8 * k, h - 1.8 * k),
            Radius.circular(13 * k),
          ),
          stroke..strokeWidth = 1.2 * k,
        );
      case FombokCalendarMarkStyle.double:
        final paint = stroke..strokeWidth = 2 * k;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(1.1 * k, 1.1 * k, w - 2.2 * k, h - 2.2 * k),
            Radius.circular(12 * k),
          ),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(5.1 * k, 5.1 * k, w - 10.2 * k, h - 10.2 * k),
            Radius.circular(8 * k),
          ),
          paint,
        );
      case FombokCalendarMarkStyle.bold:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(1.5 * k, 1.5 * k, w - 3 * k, h - 3 * k),
            Radius.circular(11 * k),
          ),
          stroke..strokeWidth = 3 * k,
        );
      case FombokCalendarMarkStyle.sharp:
        final path = Path()
          ..moveTo(w / 2, 0)
          ..lineTo(w, h / 2)
          ..lineTo(w / 2, h)
          ..lineTo(0, h / 2)
          ..close();
        canvas.drawPath(path, stroke..strokeWidth = 2.2 * k);
    }
  }

  @override
  bool shouldRepaint(_FombokSelectionMarkPainter oldDelegate) =>
      oldDelegate.style != style ||
      oldDelegate.color != color ||
      oldDelegate.day != day;
}
