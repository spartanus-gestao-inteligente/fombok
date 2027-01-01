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

/// Internal calendar dialog content; it is a behavior of the date field and
/// is not part of the exported Fombok API (decision 0085).
class _FombokDatePickerDialog extends StatelessWidget {
  const _FombokDatePickerDialog({required this.descriptor, this.initialDate});

  final FombokFieldDescriptor descriptor;
  final FombokLocalDate? initialDate;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = _fombokCalendarColor(
      descriptor.calendarBackgroundColor,
      _fombokCalendarDefaultBackground,
    );
    final arrowColor = _fombokCalendarColor(
      descriptor.calendarArrowColor,
      _fombokCalendarDefaultArrow,
    );
    final fontColor = _fombokCalendarColor(
      descriptor.calendarFontColor,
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
          localeTag: descriptor.resolvedCalendarLocale,
          dateRange: descriptor.resolvedDateRange,
          initialDate: initialDate,
          backgroundColor: backgroundColor,
          arrowColor: arrowColor,
          fontColor: fontColor,
          fontFamily: descriptor.calendarFontFamily,
          arrowStyle: descriptor.resolvedArrowStyle,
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
  FombokLocalDate? initialDate,
}) {
  return showDialog<_FombokDateSelection>(
    context: context,
    builder: (_) => _FombokDatePickerDialog(
      descriptor: descriptor,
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
    this.arrowStyle = FombokCalendarArrowStyle.defaultStyle,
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
  final FombokCalendarArrowStyle arrowStyle;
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _monthHeaderFocus.requestFocus();
      }
    });
  }

  /// Closes the calendar on Escape through the global keyboard handlers, so
  /// the key reaches the dialog even when the DOM focus is on a Web semantics
  /// node instead of a Flutter focus node (W-03).
  bool _handleHardwareKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return false;
    }
    if (!mounted) {
      return false;
    }
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      return false;
    }
    Navigator.of(context).pop();
    return true;
  }

  @override
  void dispose() {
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
    final style = widget.arrowStyle;
    return IconButton(
      key: key,
      tooltip: label,
      color: widget.arrowColor,
      disabledColor: widget.arrowColor.withAlpha(70),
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

  Widget _buildHeader(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final Widget title;
    switch (_mode) {
      case _FombokCalendarViewMode.days:
        title = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              key: const ValueKey('fombok_calendar_month'),
              focusNode: _monthHeaderFocus,
              onTap: _openMonths,
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Text(
                  _symbols.monthName(_viewMonth),
                  style: _textStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(width: 2),
            InkWell(
              key: const ValueKey('fombok_calendar_year'),
              focusNode: _yearHeaderFocus,
              onTap: _openYears,
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Text(
                  '$_viewYear',
                  style: _textStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        );
      case _FombokCalendarViewMode.months:
        title = InkWell(
          key: const ValueKey('fombok_calendar_year'),
          focusNode: _yearHeaderFocus,
          onTap: _openYears,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Text(
              '$_viewYear',
              style: _textStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
          ),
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
    final cell = Container(
      alignment: Alignment.center,
      decoration: selected
          ? BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: widget.arrowColor, width: 1.5),
            )
          : null,
      child: lunar == null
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
            ),
    );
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
        child: ExcludeSemantics(child: cell),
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
            child: ExcludeSemantics(
              child: Container(
                margin: const EdgeInsets.all(3),
                alignment: Alignment.center,
                decoration: selected
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: widget.arrowColor),
                      )
                    : null,
                child: Text(
                  _symbols.monthName(month),
                  style: _textStyle(fontSize: 13, color: color),
                ),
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
            child: ExcludeSemantics(
              child: Container(
                margin: const EdgeInsets.all(3),
                alignment: Alignment.center,
                decoration: selected
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: widget.arrowColor),
                      )
                    : null,
                child: Text(
                  '$year',
                  style: _textStyle(fontSize: 13, color: color),
                ),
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
/// (decision 0088) in a 24 x 24 box. The left arrow is the exact horizontal
/// mirror of the right arrow.
class _FombokCalendarArrowPainter extends CustomPainter {
  const _FombokCalendarArrowPainter({
    required this.style,
    required this.pointsRight,
    required this.color,
  });

  final FombokCalendarArrowStyle style;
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
      case FombokCalendarArrowStyle.chevronBold:
        canvas.drawPath(
          Path()
            ..moveTo(9.6, 6.4)
            ..lineTo(15, 12)
            ..lineTo(9.6, 17.6),
          stroke..strokeWidth = 3.4,
        );
      case FombokCalendarArrowStyle.triangle:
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
      case FombokCalendarArrowStyle.circled:
        canvas.drawCircle(const Offset(12, 12), 8.2, stroke..strokeWidth = 1.6);
        canvas.drawPath(
          Path()
            ..moveTo(10, 7.6)
            ..lineTo(14.2, 12)
            ..lineTo(10, 16.4),
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = 1.9,
        );
      case FombokCalendarArrowStyle.double:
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
