import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/fombok.dart';
import 'package:fombok/ui.dart';
import 'package:material_ui/material_ui.dart';

FombokFieldDescriptor _dateDescriptor({
  String className = 'CalendarModel',
  String fieldName = 'calendarDate',
  bool optional = true,
  String locale = 'pt-BR',
}) {
  return FombokFieldDescriptor(
    className: className,
    fieldName: fieldName,
    type: FombokFieldType.date,
    optional: optional,
    inputFormatter: FombokDateRule.formatInput,
    parser: FombokDateRule.parse,
    outputFormatter: FombokDateRule.formatOutput,
    validator: FombokDateRule.validate,
    datePattern: 'dd/MM/yyyy',
    locale: locale,
  );
}

Widget _app(Widget child, {bool rtl = false}) {
  return MaterialApp(
    builder: (context, navigator) => Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: navigator ?? const SizedBox.shrink(),
    ),
    home: Scaffold(body: child),
  );
}

Future<void> _pumpField(
  WidgetTester tester,
  FombokFieldDescriptor descriptor, {
  Object? initialValue,
  ValueChanged<FombokFieldValue>? onChanged,
  bool rtl = false,
  bool graphicCalendar = true,
  String? calendarLocale,
  int? backgroundColor,
  int? arrowColor,
  int? fontColor,
  String? fontFamily,
  String? databaseType,
  FombokCalendarMarkStyle? markStyle,
  bool calendarIcon = false,
  int? calendarIconColor,
}) async {
  FombokFieldDescriptorRegistry.register(descriptor);
  await tester.pumpWidget(
    _app(
      FombokTextField(
        modelKey: descriptor.className,
        field: descriptor.fieldName,
        initialValue: initialValue,
        onChanged: onChanged,
        graphicCalendar: graphicCalendar,
        calendarLocale: calendarLocale,
        calendarBackgroundColor: backgroundColor,
        calendarArrowColor: arrowColor,
        calendarFontColor: fontColor,
        calendarFontFamily: fontFamily,
        databaseType: databaseType,
        calendarMarkStyle: markStyle,
        calendarIcon: calendarIcon,
        calendarIconColor: calendarIconColor,
      ),
      rtl: rtl,
    ),
  );
  await tester.pump();
}

Key _openKey(FombokFieldDescriptor descriptor) => ValueKey(
  'fombok_calendar_open_${descriptor.className}_${descriptor.fieldName}',
);

Key _clearKey(FombokFieldDescriptor descriptor) => ValueKey(
  'fombok_calendar_clear_${descriptor.className}_${descriptor.fieldName}',
);

Future<void> _openCalendar(
  WidgetTester tester,
  FombokFieldDescriptor descriptor,
) async {
  await tester.tap(find.byType(TextFormField));
  await tester.pumpAndSettle();
}

Finder _dayCell(int year, int month, int day) => find.byKey(
  ValueKey(
    'fombok_calendar_day_'
    '${year.toString().padLeft(4, '0')}-'
    '${month.toString().padLeft(2, '0')}-'
    '${day.toString().padLeft(2, '0')}',
  ),
);

String? _focusedKey() {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) {
    return null;
  }
  String? found;
  context.visitAncestorElements((element) {
    final key = element.widget.key;
    if (key is ValueKey<String>) {
      found = key.value;
      return false;
    }
    return true;
  });
  return found;
}

Future<void> _pressTab(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  await tester.pump();
}

Future<bool> _focusKey(
  WidgetTester tester,
  String target, {
  int maxTabs = 100,
}) async {
  for (var i = 0; i < maxTabs; i++) {
    if (_focusedKey() == target) {
      return true;
    }
    await _pressTab(tester);
  }
  return _focusedKey() == target;
}

void main() {
  setUp(() {
    FombokFieldDescriptorRegistry.clear();
    FombokModelValues.clear();
  });

  group('graphic calendar behavior (0085)', () {
    testWidgets('graphicCalendar true is readOnly and opens a dialog', (
      tester,
    ) async {
      final descriptor = _dateDescriptor();
      FombokFieldValue? last;
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
        onChanged: (value) => last = value,
      );

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.readOnly, isTrue);
      expect(find.text('14/05/2027'), findsOneWidget);

      await _openCalendar(tester, descriptor);
      expect(
        find.byKey(const ValueKey('fombok_calendar_dialog')),
        findsOneWidget,
      );
      expect(find.text('maio'), findsOneWidget);
      expect(find.text('2027'), findsOneWidget);

      await tester.tap(_dayCell(2027, 5, 20));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('fombok_calendar_dialog')),
        findsNothing,
      );
      expect(find.text('20/05/2027'), findsOneWidget);
      expect(last?.parsed, '2027-05-20');
      expect(last?.isValid, isTrue);
    });

    testWidgets('tapping the readOnly field opens the dialog', (tester) async {
      final descriptor = _dateDescriptor(className: 'CalendarTap');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
      );
      await tester.tap(find.byType(TextFormField));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('fombok_calendar_dialog')),
        findsOneWidget,
      );
      await tester.tap(_dayCell(2027, 5, 14));
      await tester.pumpAndSettle();
    });

    testWidgets(
      'calendarIcon false omits the Fombok icon and keeps the field behavior',
      (tester) async {
        final descriptor = _dateDescriptor(className: 'CalendarIconOff');
        await _pumpField(
          tester,
          descriptor,
          initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
        );
        expect(find.byKey(_openKey(descriptor)), findsNothing);
        expect(find.byIcon(Icons.calendar_today_outlined), findsNothing);
        expect(find.byKey(_clearKey(descriptor)), findsOneWidget);
        expect(
          tester
              .widget<TextField>(
                find.descendant(
                  of: find.byType(TextFormField),
                  matching: find.byType(TextField),
                ),
              )
              .readOnly,
          isTrue,
        );

        await tester.tap(find.byType(TextFormField));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('fombok_calendar_dialog')),
          findsOneWidget,
        );
        await tester.tap(_dayCell(2027, 5, 20));
        await tester.pumpAndSettle();
        expect(find.text('20/05/2027'), findsOneWidget);

        await tester.tap(find.byKey(_clearKey(descriptor)));
        await tester.pump();
        expect(find.text('20/05/2027'), findsNothing);
        expect(find.byKey(_clearKey(descriptor)), findsNothing);
      },
    );

    testWidgets('calendarIcon true shows the Fombok calendar icon with clear', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'CalendarIconOn');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
        calendarIcon: true,
      );
      expect(find.byKey(_openKey(descriptor)), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(_openKey(descriptor)),
          matching: find.byIcon(Icons.calendar_today_outlined),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Icon>(
              find.descendant(
                of: find.byKey(_openKey(descriptor)),
                matching: find.byType(Icon),
              ),
            )
            .color,
        isNull,
      );
      expect(find.byKey(_clearKey(descriptor)), findsOneWidget);
      await tester.tap(find.byKey(_openKey(descriptor)));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('fombok_calendar_dialog')),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_clearKey(descriptor)));
      await tester.pump();
      expect(find.text('14/05/2027'), findsNothing);
    });

    testWidgets('calendarIconColor colors only the internal calendar icon', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'CalendarIconColor');
      final colored = _dateDescriptor(className: 'CalendarIconColored');
      await _pumpField(
        tester,
        colored,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
        calendarIcon: true,
        calendarIconColor: 0xFFD9A83F,
        arrowColor: 0xFF445566,
      );
      final icon = tester.widget<Icon>(
        find.descendant(
          of: find.byKey(_openKey(colored)),
          matching: find.byType(Icon),
        ),
      );
      expect(icon.color, const Color(0xFFD9A83F));
      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.decoration?.fillColor, isNull);
      expect(textField.decoration?.filled, isNot(isTrue));

      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
        calendarIcon: true,
      );
      final defaultIcon = tester.widget<Icon>(
        find.descendant(
          of: find.byKey(_openKey(descriptor)),
          matching: find.byType(Icon),
        ),
      );
      expect(defaultIcon.color, isNull);
    });

    testWidgets('graphicCalendar false keeps the masked typing', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'TypedDate');
      FombokFieldValue? last;
      await _pumpField(
        tester,
        descriptor,
        onChanged: (value) => last = value,
        graphicCalendar: false,
      );

      expect(find.byKey(_openKey(descriptor)), findsNothing);
      await tester.enterText(find.byType(TextFormField), '14052027');
      await tester.pump();
      expect(find.text('14/05/2027'), findsOneWidget);
      expect(last?.parsed, '2027-05-14');
    });

    testWidgets('arrows navigate months and the month/year grids expand', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'CalendarNavigation');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
      );
      await _openCalendar(tester, descriptor);

      await tester.tap(find.byKey(const ValueKey('fombok_calendar_next')));
      await tester.pump();
      expect(find.text('junho'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_previous')));
      await tester.pump();
      expect(find.text('maio'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('fombok_calendar_month')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('fombok_calendar_month_grid')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_month_8')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('fombok_calendar_day_grid')),
        findsOneWidget,
      );
      expect(find.text('agosto'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('fombok_calendar_year')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('fombok_calendar_year_grid')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('fombok_calendar_year_2027')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_next')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('fombok_calendar_year_2030')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_previous')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_year_2024')));
      await tester.pump();
      expect(find.text('2024'), findsOneWidget);
      expect(find.text('agosto'), findsOneWidget);
    });

    testWidgets('applies background, arrow and font colors', (tester) async {
      final descriptor = _dateDescriptor(className: 'CalendarColors');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
        backgroundColor: 0xFF112233,
        arrowColor: 0xFF445566,
        fontColor: 0xFF778899,
      );
      await _openCalendar(tester, descriptor);

      final surface = tester.widget<Material>(
        find.byKey(const ValueKey('fombok_calendar_surface')),
      );
      expect(surface.color, const Color(0xFF112233));
      final previous = tester.widget<IconButton>(
        find.byKey(const ValueKey('fombok_calendar_previous')),
      );
      expect(previous.color, const Color(0xFF445566));
      final dayText = tester.widget<Text>(
        find.descendant(of: _dayCell(2027, 5, 14), matching: find.byType(Text)),
      );
      expect(dayText.style?.color, const Color(0xFF778899));
    });

    testWidgets('shows the names of each calendar locale '
        'including the Chinese locales', (tester) async {
      const cases = <({String tag, String month, String weekday})>[
        (tag: 'pt-BR', month: 'maio', weekday: 'dom'),
        (tag: 'en', month: 'May', weekday: 'Sun'),
        (tag: 'es', month: 'mayo', weekday: 'lun'),
        (tag: 'fr', month: 'mai', weekday: 'lun'),
        (tag: 'ja', month: '5月', weekday: '日'),
        (tag: 'zh', month: '五月', weekday: '周日'),
      ];
      for (var index = 0; index < cases.length; index++) {
        final entry = cases[index];
        final descriptor = _dateDescriptor(className: 'CalendarLocale$index');
        await _pumpField(
          tester,
          descriptor,
          initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
          calendarLocale: entry.tag,
        );
        await _openCalendar(tester, descriptor);
        expect(find.text(entry.month), findsWidgets, reason: entry.tag);
        expect(find.text(entry.weekday), findsWidgets, reason: entry.tag);
        await tester.tap(_dayCell(2027, 5, 14));
        await tester.pumpAndSettle();
      }

      for (final tag in const ['zh-chinese', 'zh-lunar']) {
        final chinese = _dateDescriptor(className: 'CalendarChinese$tag');
        await _pumpField(
          tester,
          chinese,
          initialValue: FombokLocalDate(year: 2026, month: 2, day: 17),
          calendarLocale: tag,
        );
        await _openCalendar(tester, chinese);
        expect(find.text('二月'), findsWidgets, reason: tag);
        expect(find.text('周日'), findsWidgets, reason: tag);
        expect(find.textContaining('农历'), findsOneWidget, reason: tag);
        expect(find.textContaining('丙午年正月初一'), findsOneWidget, reason: tag);
        expect(find.text('正月'), findsOneWidget, reason: tag);
        await tester.tap(_dayCell(2026, 2, 17));
        await tester.pumpAndSettle();
      }

      final outside = _dateDescriptor(className: 'CalendarChineseOutside');
      await _pumpField(
        tester,
        outside,
        initialValue: FombokLocalDate(year: 1899, month: 5, day: 14),
        calendarLocale: 'zh-chinese',
      );
      await _openCalendar(tester, outside);
      expect(find.textContaining('农历'), findsNothing);
      expect(find.text('五月'), findsWidgets);
      await tester.tap(_dayCell(1899, 5, 14));
      await tester.pumpAndSettle();
    });

    testWidgets('MySQL disables years below 1000 while Dart accepts 0001', (
      tester,
    ) async {
      final mysql = _dateDescriptor(className: 'CalendarMysql');
      await _pumpField(
        tester,
        mysql,
        initialValue: FombokLocalDate(year: 1000, month: 1, day: 1),
        databaseType: 'mysql',
      );
      await _openCalendar(tester, mysql);
      expect(
        tester.widget<InkWell>(_dayCell(1000, 1, 1)).onTap,
        isNotNull,
        reason: '1000-01-01 is the first MySQL date',
      );
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_year')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('fombok_calendar_year_999')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<InkWell>(
              find.byKey(const ValueKey('fombok_calendar_year_999')),
            )
            .onTap,
        isNull,
      );
      expect(
        tester
            .widget<InkWell>(
              find.byKey(const ValueKey('fombok_calendar_year_1000')),
            )
            .onTap,
        isNotNull,
      );
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_year_1000')));
      await tester.pump();
      await tester.tap(_dayCell(1000, 1, 1));
      await tester.pumpAndSettle();

      final dart = _dateDescriptor(className: 'CalendarDart');
      await _pumpField(
        tester,
        dart,
        initialValue: FombokLocalDate(year: 1, month: 1, day: 1),
      );
      await _openCalendar(tester, dart);
      expect(tester.widget<InkWell>(_dayCell(1, 1, 1)).onTap, isNotNull);
      await tester.tap(_dayCell(1, 1, 1));
      await tester.pumpAndSettle();
    });

    testWidgets('optional fields can clear from the field and the dialog', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'CalendarOptional');
      FombokFieldValue? last;
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
        onChanged: (value) => last = value,
      );
      expect(find.byKey(_clearKey(descriptor)), findsOneWidget);
      await tester.tap(find.byKey(_clearKey(descriptor)));
      await tester.pump();
      expect(find.text('14/05/2027'), findsNothing);
      expect(last?.parsed, isNull);
      expect(find.byKey(_clearKey(descriptor)), findsNothing);

      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
      );
      await _openCalendar(tester, descriptor);
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_clear')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('fombok_calendar_dialog')),
        findsNothing,
      );
      expect(find.text('14/05/2027'), findsNothing);

      final required = _dateDescriptor(
        className: 'CalendarRequired',
        optional: false,
      );
      await _pumpField(
        tester,
        required,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
      );
      expect(find.byKey(_clearKey(required)), findsNothing);
    });

    testWidgets('exposes accessible labels and respects RTL', (tester) async {
      final handle = tester.ensureSemantics();
      final descriptor = _dateDescriptor(className: 'CalendarSemantics');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
      );
      await _openCalendar(tester, descriptor);
      expect(find.bySemanticsLabel('14 de maio de 2027'), findsOneWidget);
      expect(
        tester.getSemantics(
          find.byKey(const ValueKey('fombok_calendar_previous')),
        ),
        matchesSemantics(
          tooltip: 'Anterior',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.byKey(const ValueKey('fombok_calendar_next'))),
        matchesSemantics(
          tooltip: 'Próximo',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(
        find.bySemanticsLabel(RegExp('Calendário, maio 2027')),
        findsOneWidget,
      );
      await tester.tap(_dayCell(2027, 5, 14));
      await tester.pumpAndSettle();

      final rtl = _dateDescriptor(className: 'CalendarRtl');
      await _pumpField(
        tester,
        rtl,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
        rtl: true,
        calendarLocale: 'en',
      );
      await _openCalendar(tester, rtl);
      expect(
        find.byKey(const ValueKey('fombok_calendar_previous_ring_right')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('fombok_calendar_next_ring_left')),
        findsOneWidget,
      );
      expect(find.text('May'), findsOneWidget);
      handle.dispose();
    });
  });

  group('calendar keyboard, focus and upper bound (W-01, Observation 2)', () {
    testWidgets('initial focus is in the dialog and Tab visits every control', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'CalendarTab');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
      );
      await _openCalendar(tester, descriptor);
      expect(_focusedKey(), 'fombok_calendar_month');

      final visited = <String>{};
      for (var i = 0; i < 60; i++) {
        final key = _focusedKey();
        if (key != null) {
          visited.add(key);
        }
        await _pressTab(tester);
      }
      expect(visited, contains('fombok_calendar_previous'));
      expect(visited, contains('fombok_calendar_next'));
      expect(visited, contains('fombok_calendar_month'));
      expect(visited, contains('fombok_calendar_year'));
      expect(visited, contains('fombok_calendar_day_2027-05-14'));
      expect(visited, contains('fombok_calendar_clear'));
    });

    testWidgets('arrows are single named focusable buttons (W-02)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final descriptor = _dateDescriptor(className: 'CalendarArrowSemantics');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
      );
      await _openCalendar(tester, descriptor);

      expect(await _focusKey(tester, 'fombok_calendar_next'), isTrue);
      final nextNode = tester.getSemantics(
        find.byKey(const ValueKey('fombok_calendar_next')),
      );
      expect(nextNode.tooltip, 'Próximo');
      expect(nextNode.childrenCount, 0);
      expect(
        nextNode,
        matchesSemantics(
          tooltip: 'Próximo',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          isFocused: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );

      expect(await _focusKey(tester, 'fombok_calendar_previous'), isTrue);
      final previousNode = tester.getSemantics(
        find.byKey(const ValueKey('fombok_calendar_previous')),
      );
      expect(previousNode.tooltip, 'Anterior');
      expect(previousNode.childrenCount, 0);
      expect(
        previousNode,
        matchesSemantics(
          tooltip: 'Anterior',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          isFocused: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('Enter selects a focused day and restores focus to the field', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'CalendarEnterDay');
      FombokFieldValue? last;
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
        onChanged: (value) => last = value,
      );
      await _openCalendar(tester, descriptor);
      expect(await _focusKey(tester, 'fombok_calendar_day_2027-05-20'), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('fombok_calendar_dialog')),
        findsNothing,
      );
      expect(last?.parsed, '2027-05-20');
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus,
        isTrue,
      );
    });

    testWidgets('Space expands months and Enter picks a month and a year', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'CalendarKeyboardGrids');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2020, month: 5, day: 14),
      );
      await _openCalendar(tester, descriptor);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('fombok_calendar_month_grid')),
        findsOneWidget,
      );
      expect(_focusedKey(), 'fombok_calendar_month_5');
      await _pressTab(tester);
      expect(_focusedKey(), 'fombok_calendar_month_6');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('fombok_calendar_day_grid')),
        findsOneWidget,
      );
      expect(find.text('junho'), findsOneWidget);
      expect(_focusedKey(), 'fombok_calendar_month');

      await _pressTab(tester);
      expect(_focusedKey(), 'fombok_calendar_year');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('fombok_calendar_year_grid')),
        findsOneWidget,
      );
      expect(_focusedKey(), 'fombok_calendar_year_2020');
      await _pressTab(tester);
      expect(_focusedKey(), 'fombok_calendar_year_2021');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('2021'), findsOneWidget);
      expect(find.text('junho'), findsOneWidget);
    });

    testWidgets('Escape and the barrier close the dialog and restore focus', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'CalendarEscape');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
      );
      await _openCalendar(tester, descriptor);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('fombok_calendar_dialog')),
        findsNothing,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus,
        isTrue,
      );

      await _openCalendar(tester, descriptor);
      expect(
        find.byKey(const ValueKey('fombok_calendar_dialog')),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('fombok_calendar_dialog')),
        findsNothing,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus,
        isTrue,
      );
    });

    testWidgets(
      'Escape closes the dialog with no focused Flutter node (W-03)',
      (tester) async {
        final handle = tester.ensureSemantics();
        final descriptor = _dateDescriptor(
          className: 'CalendarEscapeSemantics',
        );
        await _pumpField(
          tester,
          descriptor,
          initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
        );
        await _openCalendar(tester, descriptor);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        expect(
          find.byKey(const ValueKey('fombok_calendar_dialog')),
          findsOneWidget,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('fombok_calendar_dialog')),
          findsNothing,
        );
        expect(
          tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus,
          isTrue,
        );
        handle.dispose();
      },
    );

    testWidgets('header arrows have transparent focus and hover overlays', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'CalendarArrowOverlay');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
      );
      await _openCalendar(tester, descriptor);

      expect(await _focusKey(tester, 'fombok_calendar_next'), isTrue);
      final next = tester.widget<IconButton>(
        find.byKey(const ValueKey('fombok_calendar_next')),
      );
      expect(next.tooltip, 'Próximo');
      expect(next.focusColor, Colors.transparent);
      expect(next.hoverColor, Colors.transparent);
      expect(next.highlightColor, Colors.transparent);
      expect(next.splashColor, Colors.transparent);
      for (final state in const [
        WidgetState.focused,
        WidgetState.hovered,
        WidgetState.pressed,
      ]) {
        expect(
          next.style?.overlayColor?.resolve({state}),
          Colors.transparent,
          reason: '$state',
        );
      }
      final previous = tester.widget<IconButton>(
        find.byKey(const ValueKey('fombok_calendar_previous')),
      );
      expect(previous.tooltip, 'Anterior');
      expect(previous.focusColor, Colors.transparent);
      expect(previous.hoverColor, Colors.transparent);
      expect(previous.highlightColor, Colors.transparent);
      expect(previous.splashColor, Colors.transparent);
      expect(
        previous.style?.overlayColor?.resolve({WidgetState.focused}),
        Colors.transparent,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.text('junho'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    });

    testWidgets(
      'header buttons have no state overlay and use a focus underline',
      (tester) async {
        final descriptor = _dateDescriptor(className: 'CalendarHeaderFocus');
        await _pumpField(
          tester,
          descriptor,
          initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
          arrowColor: 0xFF445566,
        );
        await _openCalendar(tester, descriptor);

        List<BoxBorder?> headerBorders(String keyValue) {
          final boxes = tester.widgetList<DecoratedBox>(
            find.descendant(
              of: find.byKey(ValueKey(keyValue)),
              matching: find.byType(DecoratedBox),
            ),
          );
          return boxes
              .map(
                (box) => box.decoration is BoxDecoration
                    ? (box.decoration as BoxDecoration).border
                    : null,
              )
              .where((border) => border != null)
              .toList();
        }

        final monthInk = tester.widget<InkWell>(
          find.byKey(const ValueKey('fombok_calendar_month')),
        );
        expect(
          monthInk.overlayColor?.resolve({WidgetState.focused}),
          Colors.transparent,
        );
        expect(monthInk.splashColor, Colors.transparent);
        expect(monthInk.highlightColor, Colors.transparent);
        expect(monthInk.hoverColor, Colors.transparent);
        expect(monthInk.focusColor, Colors.transparent);
        expect(_focusedKey(), 'fombok_calendar_month');
        final monthBorders = headerBorders('fombok_calendar_month');
        expect(monthBorders, hasLength(1));
        final monthBorder = monthBorders.single! as Border;
        expect(monthBorder.bottom.color, const Color(0xFF445566));
        expect(monthBorder.bottom.width, 1.5);
        expect(headerBorders('fombok_calendar_year'), isEmpty);

        await _pressTab(tester);
        expect(_focusedKey(), 'fombok_calendar_year');
        expect(headerBorders('fombok_calendar_month'), isEmpty);
        final yearBorders = headerBorders('fombok_calendar_year');
        expect(yearBorders, hasLength(1));
        expect(
          (yearBorders.single! as Border).bottom.color,
          const Color(0xFF445566),
        );
        final yearInk = tester.widget<InkWell>(
          find.byKey(const ValueKey('fombok_calendar_year')),
        );
        expect(
          yearInk.overlayColor?.resolve({WidgetState.focused}),
          Colors.transparent,
        );
      },
    );

    testWidgets('Escape closes only the dialog once in normal mode (W-04)', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'CalendarSinglePop');
      FombokFieldDescriptorRegistry.register(descriptor);
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const ValueKey('push_calendar_page'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        body: Center(
                          child: FombokTextField(
                            modelKey: descriptor.className,
                            field: descriptor.fieldName,
                            initialValue: const FombokLocalDate(
                              year: 2027,
                              month: 5,
                              day: 14,
                            ),
                            graphicCalendar: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('Abrir página'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('push_calendar_page')));
      await tester.pumpAndSettle();
      await _openCalendar(tester, descriptor);
      expect(
        find.byKey(const ValueKey('fombok_calendar_dialog')),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('fombok_calendar_dialog')),
        findsNothing,
      );
      expect(find.byType(FombokTextField), findsOneWidget);
      expect(find.byKey(const ValueKey('push_calendar_page')), findsNothing);
    });

    testWidgets(
      'Escape with semantics and no focused Flutter node closes only the '
      'dialog (W-03, W-04)',
      (tester) async {
        final handle = tester.ensureSemantics();
        final descriptor = _dateDescriptor(
          className: 'CalendarSemanticsSinglePop',
        );
        FombokFieldDescriptorRegistry.register(descriptor);
        await tester.pumpWidget(
          _app(
            Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    key: const ValueKey('push_semantics_page'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => Scaffold(
                          body: Center(
                            child: FombokTextField(
                              modelKey: descriptor.className,
                              field: descriptor.fieldName,
                              initialValue: const FombokLocalDate(
                                year: 2027,
                                month: 5,
                                day: 14,
                              ),
                              graphicCalendar: true,
                            ),
                          ),
                        ),
                      ),
                    ),
                    child: const Text('Abrir página'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.byKey(const ValueKey('push_semantics_page')));
        await tester.pumpAndSettle();
        await _openCalendar(tester, descriptor);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('fombok_calendar_dialog')),
          findsNothing,
        );
        expect(find.byType(FombokTextField), findsOneWidget);
        expect(find.byKey(const ValueKey('push_semantics_page')), findsNothing);
        expect(
          tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus,
          isTrue,
        );
        handle.dispose();
      },
    );

    testWidgets('Escape is left to other routes above the calendar (W-03)', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'CalendarEscapeRoute');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
      );
      await _openCalendar(tester, descriptor);
      final calendarContext = tester.element(
        find.byKey(const ValueKey('fombok_calendar_dialog')),
      );
      showDialog<void>(
        context: calendarContext,
        builder: (_) => const AlertDialog(content: Text('Other dialog')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Other dialog'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Other dialog'), findsNothing);
      expect(
        find.byKey(const ValueKey('fombok_calendar_dialog')),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('fombok_calendar_dialog')),
        findsNothing,
      );
    });

    testWidgets('next arrow stops at the maximum selectable month and the '
        'year grid page stops too', (tester) async {
      final descriptor = _dateDescriptor(className: 'CalendarMaxBound');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 9999, month: 12, day: 15),
      );
      await _openCalendar(tester, descriptor);
      expect(find.text('dezembro'), findsOneWidget);
      expect(find.text('9999'), findsOneWidget);
      final next = tester.widget<IconButton>(
        find.byKey(const ValueKey('fombok_calendar_next')),
      );
      expect(next.onPressed, isNull);
      expect(tester.widget<InkWell>(_dayCell(9999, 12, 31)).onTap, isNotNull);
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_year')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('fombok_calendar_year_9999')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<InkWell>(
              find.byKey(const ValueKey('fombok_calendar_year_10000')),
            )
            .onTap,
        isNull,
      );
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('fombok_calendar_next')),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('previous arrow stops at the minimum selectable month', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'CalendarMinBound');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 1, month: 1, day: 1),
      );
      await _openCalendar(tester, descriptor);
      final previous = tester.widget<IconButton>(
        find.byKey(const ValueKey('fombok_calendar_previous')),
      );
      expect(previous.onPressed, isNull);
      expect(tester.widget<InkWell>(_dayCell(1, 1, 1)).onTap, isNotNull);
    });
  });

  group('calendar mark styles (0089)', () {
    testWidgets('default draws the ring arrow and ring selected marks', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'CalendarMarkDefault');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
      );
      await _openCalendar(tester, descriptor);
      expect(
        find.byKey(const ValueKey('fombok_calendar_previous_ring_left')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('fombok_calendar_next_ring_right')),
        findsOneWidget,
      );
      final arrowPaint = tester.widget<CustomPaint>(
        find.byKey(const ValueKey('fombok_calendar_previous_ring_left')),
      );
      expect(arrowPaint.size.width, 24);
      expect(arrowPaint.size.height, 24);
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('fombok_calendar_previous')),
            )
            .tooltip,
        'Anterior',
      );
      expect(
        find.byKey(const ValueKey('fombok_calendar_day_mark_ring_2027-05-14')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_month')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('fombok_calendar_month_mark_ring_5')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_year')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('fombok_calendar_year_mark_ring_2027')),
        findsOneWidget,
      );
    });

    testWidgets('each style draws mirrored arrows, selected marks and keeps '
        'navigation', (tester) async {
      for (final style in FombokCalendarMarkStyle.values) {
        final styleName = style.wireName;
        final descriptor = _dateDescriptor(
          className: 'CalendarMark_$styleName',
        );
        await _pumpField(
          tester,
          descriptor,
          initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
          markStyle: style,
          arrowColor: 0xFF445566,
        );
        await _openCalendar(tester, descriptor);
        expect(
          find.byKey(ValueKey('fombok_calendar_previous_${styleName}_left')),
          findsOneWidget,
          reason: styleName,
        );
        expect(
          find.byKey(ValueKey('fombok_calendar_next_${styleName}_right')),
          findsOneWidget,
          reason: styleName,
        );
        expect(
          find.byKey(
            ValueKey('fombok_calendar_day_mark_${styleName}_2027-05-14'),
          ),
          findsOneWidget,
          reason: styleName,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('fombok_calendar_previous')),
            matching: find.byType(Icon),
          ),
          findsNothing,
          reason: styleName,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('fombok_calendar_next')),
            matching: find.byType(Icon),
          ),
          findsNothing,
          reason: styleName,
        );
        final next = tester.widget<IconButton>(
          find.byKey(const ValueKey('fombok_calendar_next')),
        );
        expect(next.tooltip, 'Próximo', reason: styleName);
        expect(next.color, const Color(0xFF445566), reason: styleName);
        await tester.tap(find.byKey(const ValueKey('fombok_calendar_next')));
        await tester.pump();
        expect(find.text('junho'), findsOneWidget, reason: styleName);
        await tester.tap(
          find.byKey(const ValueKey('fombok_calendar_previous')),
        );
        await tester.pump();
        expect(find.text('maio'), findsOneWidget, reason: styleName);
        await tester.tap(find.byKey(const ValueKey('fombok_calendar_month')));
        await tester.pump();
        expect(
          find.byKey(ValueKey('fombok_calendar_month_mark_${styleName}_5')),
          findsOneWidget,
          reason: styleName,
        );
        await tester.tap(find.byKey(const ValueKey('fombok_calendar_year')));
        await tester.pump();
        expect(
          find.byKey(ValueKey('fombok_calendar_year_mark_${styleName}_2027')),
          findsOneWidget,
          reason: styleName,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('RTL mirrors the chosen style and semantics stay intact', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final descriptor = _dateDescriptor(className: 'CalendarMarkRtl');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
        rtl: true,
        markStyle: FombokCalendarMarkStyle.sharp,
      );
      await _openCalendar(tester, descriptor);
      expect(
        find.byKey(const ValueKey('fombok_calendar_previous_sharp_right')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('fombok_calendar_next_sharp_left')),
        findsOneWidget,
      );
      expect(await _focusKey(tester, 'fombok_calendar_next'), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('fombok_calendar_next')))
            .tooltip,
        'Próximo',
      );
      handle.dispose();
    });

    testWidgets('selected marks have no fill and cells have no state overlay', (
      tester,
    ) async {
      final descriptor = _dateDescriptor(className: 'CalendarSelectedMark');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
        arrowColor: 0xFF445566,
      );
      await _openCalendar(tester, descriptor);

      final dayInk = tester.widget<InkWell>(_dayCell(2027, 5, 14));
      expect(
        dayInk.overlayColor?.resolve({WidgetState.focused}),
        Colors.transparent,
      );
      expect(
        find.byKey(const ValueKey('fombok_calendar_day_mark_ring_2027-05-14')),
        findsOneWidget,
      );
      expect(
        tester
            .widgetList<DecoratedBox>(
              find.descendant(
                of: _dayCell(2027, 5, 14),
                matching: find.byType(DecoratedBox),
              ),
            )
            .where(
              (box) =>
                  box.decoration is BoxDecoration &&
                  (box.decoration as BoxDecoration).color != null,
            ),
        isEmpty,
      );

      await tester.tap(find.byKey(const ValueKey('fombok_calendar_month')));
      await tester.pump();
      final monthInk = tester.widget<InkWell>(
        find.byKey(const ValueKey('fombok_calendar_month_5')),
      );
      expect(
        monthInk.overlayColor?.resolve({WidgetState.focused}),
        Colors.transparent,
      );
      expect(
        find.byKey(const ValueKey('fombok_calendar_month_mark_ring_5')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('fombok_calendar_year')));
      await tester.pump();
      final yearInk = tester.widget<InkWell>(
        find.byKey(const ValueKey('fombok_calendar_year_2027')),
      );
      expect(
        yearInk.overlayColor?.resolve({WidgetState.focused}),
        Colors.transparent,
      );
      expect(
        find.byKey(const ValueKey('fombok_calendar_year_mark_ring_2027')),
        findsOneWidget,
      );
    });
  });

  group('calendar font family (0087)', () {
    testWidgets('applies the family to every text across locales and grids', (
      tester,
    ) async {
      const family = 'DejaVu Serif';
      const locales = [
        'pt-BR',
        'en',
        'es',
        'fr',
        'ja',
        'zh',
        'zh-chinese',
        'zh-lunar',
      ];
      void expectFamily(String locale) {
        final texts = tester.widgetList<Text>(
          find.descendant(
            of: find.byKey(const ValueKey('fombok_calendar_dialog')),
            matching: find.byType(Text),
          ),
        );
        expect(texts, isNotEmpty);
        for (final text in texts) {
          expect(
            text.style?.fontFamily,
            family,
            reason: 'text "${text.data}" in $locale',
          );
        }
      }

      for (var i = 0; i < locales.length; i++) {
        final locale = locales[i];
        final descriptor = _dateDescriptor(className: 'CalendarFont$i');
        await _pumpField(
          tester,
          descriptor,
          initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
          calendarLocale: locale,
          fontFamily: family,
        );
        await _openCalendar(tester, descriptor);
        expectFamily(locale);
        expect(
          find.byKey(const ValueKey('fombok_calendar_clear')),
          findsOneWidget,
        );
        if (locale == 'zh-chinese' || locale == 'zh-lunar') {
          expect(
            find.byKey(const ValueKey('fombok_calendar_lunar_label')),
            findsOneWidget,
          );
        }
        await tester.tap(find.byKey(const ValueKey('fombok_calendar_month')));
        await tester.pumpAndSettle();
        expectFamily('$locale months');
        await tester.tap(find.byKey(const ValueKey('fombok_calendar_year')));
        await tester.pumpAndSettle();
        expectFamily('$locale years');
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('fombok_calendar_dialog')),
          findsNothing,
        );
      }
    });

    testWidgets('omitting the family keeps the theme default', (tester) async {
      final descriptor = _dateDescriptor(className: 'CalendarFontDefault');
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
      );
      await _openCalendar(tester, descriptor);
      final texts = tester.widgetList<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('fombok_calendar_dialog')),
          matching: find.byType(Text),
        ),
      );
      expect(texts, isNotEmpty);
      for (final text in texts) {
        expect(text.style?.fontFamily, isNull);
      }
    });
  });
  group(
    'FombokTextField calendar parameter validation and date range (0091)',
    () {
      testWidgets('invalid databaseType throws a readable ArgumentError', (
        tester,
      ) async {
        final descriptor = _dateDescriptor(className: 'BadDatabaseType');
        FombokFieldDescriptorRegistry.register(descriptor);
        await tester.pumpWidget(
          _app(
            FombokTextField(
              modelKey: descriptor.className,
              field: descriptor.fieldName,
              graphicCalendar: true,
              databaseType: 'mongo',
            ),
          ),
        );
        final error = tester.takeException();
        expect(error, isA<ArgumentError>());
        expect(error.toString(), contains('databaseType'));
        expect(error.toString(), contains('dart, postgres, mysql'));
      });

      testWidgets(
        'invalid calendarLocale and ARGB values throw ArgumentError',
        (tester) async {
          final descriptor = _dateDescriptor(className: 'BadCalendarParams');
          FombokFieldDescriptorRegistry.register(descriptor);
          await tester.pumpWidget(
            _app(
              FombokTextField(
                modelKey: descriptor.className,
                field: descriptor.fieldName,
                graphicCalendar: true,
                calendarLocale: 'xx',
              ),
            ),
          );
          final localeError = tester.takeException();
          expect(localeError, isA<ArgumentError>());
          expect(localeError.toString(), contains('calendarLocale'));

          await tester.pumpWidget(
            _app(
              FombokTextField(
                modelKey: descriptor.className,
                field: descriptor.fieldName,
                graphicCalendar: true,
                calendarBackgroundColor: -1,
              ),
            ),
          );
          final colorError = tester.takeException();
          expect(colorError, isA<ArgumentError>());
          expect(colorError.toString(), contains('calendarBackgroundColor'));

          await tester.pumpWidget(
            _app(
              FombokTextField(
                modelKey: descriptor.className,
                field: descriptor.fieldName,
                graphicCalendar: true,
                calendarFontFamily: '  ',
              ),
            ),
          );
          final fontError = tester.takeException();
          expect(fontError, isA<ArgumentError>());
          expect(fontError.toString(), contains('calendarFontFamily'));
        },
      );

      testWidgets('calendarIconColor requires calendarIcon true', (
        tester,
      ) async {
        final descriptor = _dateDescriptor(className: 'IconColorRequiresIcon');
        expect(
          () => FombokTextField(
            modelKey: descriptor.className,
            field: descriptor.fieldName,
            calendarIconColor: 0xFFD9A83F,
          ),
          throwsAssertionError,
        );
      });

      testWidgets('databaseType drives date range validation', (tester) async {
        final mysqlDescriptor = _dateDescriptor(className: 'MysqlRange');
        final dartDescriptor = _dateDescriptor(className: 'DartRange');
        FombokFieldDescriptorRegistry.register(mysqlDescriptor);
        FombokFieldDescriptorRegistry.register(dartDescriptor);
        final mysqlForm = GlobalKey<FormState>();
        await tester.pumpWidget(
          _app(
            Form(
              key: mysqlForm,
              child: FombokTextField(
                modelKey: mysqlDescriptor.className,
                field: mysqlDescriptor.fieldName,
                initialValue: const FombokLocalDate(
                  year: 999,
                  month: 12,
                  day: 31,
                ),
                databaseType: 'mysql',
              ),
            ),
          ),
        );
        expect(mysqlForm.currentState!.validate(), isFalse);
        await tester.pump();
        expect(find.text('date.range'), findsOneWidget);

        final dartForm = GlobalKey<FormState>();
        await tester.pumpWidget(
          _app(
            Form(
              key: dartForm,
              child: FombokTextField(
                modelKey: dartDescriptor.className,
                field: dartDescriptor.fieldName,
                initialValue: const FombokLocalDate(
                  year: 999,
                  month: 12,
                  day: 31,
                ),
              ),
            ),
          ),
        );
        expect(dartForm.currentState!.validate(), isTrue);
      });
    },
  );
}
