import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/fombok.dart';
import 'package:fombok/ui.dart';
import 'package:material_ui/material_ui.dart';

FombokFieldDescriptor _dateDescriptor({
  String className = 'CalendarModel',
  String fieldName = 'calendarDate',
  bool optional = true,
  bool graphicCalendar = true,
  String? calendarLocale,
  int? backgroundColor,
  int? arrowColor,
  int? fontColor,
  String? databaseType,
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
    graphicCalendar: graphicCalendar,
    calendarLocale: calendarLocale,
    calendarBackgroundColor: backgroundColor,
    calendarArrowColor: arrowColor,
    calendarFontColor: fontColor,
    databaseType: databaseType,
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
}) async {
  FombokFieldDescriptorRegistry.register(descriptor);
  await tester.pumpWidget(
    _app(
      FombokTextField(
        modelKey: descriptor.className,
        field: descriptor.fieldName,
        initialValue: initialValue,
        onChanged: onChanged,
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
  await tester.tap(find.byKey(_openKey(descriptor)));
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
      expect(find.byKey(const ValueKey('fombok_calendar_dialog')), findsOneWidget);
      expect(find.text('maio'), findsOneWidget);
      expect(find.text('2027'), findsOneWidget);

      await tester.tap(_dayCell(2027, 5, 20));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('fombok_calendar_dialog')), findsNothing);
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
      expect(find.byKey(const ValueKey('fombok_calendar_dialog')), findsOneWidget);
      await tester.tap(_dayCell(2027, 5, 14));
      await tester.pumpAndSettle();
    });

    testWidgets('graphicCalendar false keeps the masked typing', (tester) async {
      final descriptor = _dateDescriptor(
        className: 'TypedDate',
        graphicCalendar: false,
      );
      FombokFieldValue? last;
      await _pumpField(tester, descriptor, onChanged: (value) => last = value);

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
      expect(find.byKey(const ValueKey('fombok_calendar_year_2027')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_next')));
      await tester.pump();
      expect(find.byKey(const ValueKey('fombok_calendar_year_2030')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_previous')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_year_2024')));
      await tester.pump();
      expect(find.text('2024'), findsOneWidget);
      expect(find.text('agosto'), findsOneWidget);
    });

    testWidgets('applies background, arrow and font colors', (tester) async {
      final descriptor = _dateDescriptor(
        className: 'CalendarColors',
        backgroundColor: 0xFF112233,
        arrowColor: 0xFF445566,
        fontColor: 0xFF778899,
      );
      await _pumpField(
        tester,
        descriptor,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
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
        find.descendant(
          of: _dayCell(2027, 5, 14),
          matching: find.byType(Text),
        ),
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
        final descriptor = _dateDescriptor(
          className: 'CalendarLocale$index',
          calendarLocale: entry.tag,
        );
        await _pumpField(
          tester,
          descriptor,
          initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
        );
        await _openCalendar(tester, descriptor);
        expect(find.text(entry.month), findsWidgets, reason: entry.tag);
        expect(find.text(entry.weekday), findsWidgets, reason: entry.tag);
        await tester.tap(_dayCell(2027, 5, 14));
        await tester.pumpAndSettle();
      }

      for (final tag in const ['zh-chinese', 'zh-lunar']) {
        final chinese = _dateDescriptor(
          className: 'CalendarChinese$tag',
          calendarLocale: tag,
        );
        await _pumpField(
          tester,
          chinese,
          initialValue: FombokLocalDate(year: 2026, month: 2, day: 17),
        );
        await _openCalendar(tester, chinese);
        expect(find.text('二月'), findsWidgets, reason: tag);
        expect(find.text('周日'), findsWidgets, reason: tag);
        expect(find.textContaining('农历'), findsOneWidget, reason: tag);
        expect(
          find.textContaining('丙午年正月初一'),
          findsOneWidget,
          reason: tag,
        );
        expect(find.text('正月'), findsOneWidget, reason: tag);
        await tester.tap(_dayCell(2026, 2, 17));
        await tester.pumpAndSettle();
      }

      final outside = _dateDescriptor(
        className: 'CalendarChineseOutside',
        calendarLocale: 'zh-chinese',
      );
      await _pumpField(
        tester,
        outside,
        initialValue: FombokLocalDate(year: 1899, month: 5, day: 14),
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
      final mysql = _dateDescriptor(
        className: 'CalendarMysql',
        databaseType: 'mysql',
      );
      await _pumpField(
        tester,
        mysql,
        initialValue: FombokLocalDate(year: 1000, month: 1, day: 1),
      );
      await _openCalendar(tester, mysql);
      expect(
        tester.widget<InkWell>(_dayCell(1000, 1, 1)).onTap,
        isNotNull,
        reason: '1000-01-01 is the first MySQL date',
      );
      await tester.tap(find.byKey(const ValueKey('fombok_calendar_year')));
      await tester.pump();
      expect(find.byKey(const ValueKey('fombok_calendar_year_999')), findsOneWidget);
      expect(
        tester.widget<InkWell>(
          find.byKey(const ValueKey('fombok_calendar_year_999')),
        ).onTap,
        isNull,
      );
      expect(
        tester.widget<InkWell>(
          find.byKey(const ValueKey('fombok_calendar_year_1000')),
        ).onTap,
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
      expect(find.byKey(const ValueKey('fombok_calendar_dialog')), findsNothing);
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
      expect(find.bySemanticsLabel('Anterior'), findsOneWidget);
      expect(find.bySemanticsLabel('Próximo'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Calendário, maio 2027')),
        findsOneWidget,
      );
      await tester.tap(_dayCell(2027, 5, 14));
      await tester.pumpAndSettle();

      final rtl = _dateDescriptor(
        className: 'CalendarRtl',
        calendarLocale: 'en',
      );
      await _pumpField(
        tester,
        rtl,
        initialValue: FombokLocalDate(year: 2027, month: 5, day: 14),
        rtl: true,
      );
      await _openCalendar(tester, rtl);
      final previousIcon = tester.widget<Icon>(
        find.descendant(
          of: find.byKey(const ValueKey('fombok_calendar_previous')),
          matching: find.byType(Icon),
        ),
      );
      expect(previousIcon.icon, Icons.chevron_right);
      expect(find.text('May'), findsOneWidget);
      handle.dispose();
    });
  });
}
