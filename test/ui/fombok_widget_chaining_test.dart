import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/fombok_generated/fombok_chaining.dart';
import 'package:fombok/ui.dart';

Future<void> _pump(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: child),
    ),
  );
}

/// The Container built by the outermost Mix box of the rendered tree.
Container _outerContainer(WidgetTester tester) {
  return tester.widget<Container>(find.byType(Container).first);
}

void main() {
  group('FombokWidgetChaining', () {
    testWidgets('padding wraps the widget in a Mix box with padding', (
      tester,
    ) async {
      await _pump(tester, const Text('Fombok').padding(16));

      expect(find.text('Fombok'), findsOneWidget);
      final box = tester.widget<Box>(find.byType(Box));
      expect(box.child, isA<Text>());
      expect(_outerContainer(tester).padding, const EdgeInsets.all(16));
    });

    testWidgets('paddingHorizontal and paddingVertical set one side pair', (
      tester,
    ) async {
      await _pump(tester, const Text('A').paddingHorizontal(8));
      expect(
        _outerContainer(tester).padding,
        const EdgeInsets.symmetric(horizontal: 8),
      );

      await _pump(tester, const Text('B').paddingVertical(4));
      expect(
        _outerContainer(tester).padding,
        const EdgeInsets.symmetric(vertical: 4),
      );
    });

    testWidgets('margin variants set the Mix box margin', (tester) async {
      await _pump(tester, const Text('A').margin(2));
      expect(_outerContainer(tester).margin, const EdgeInsets.all(2));

      await _pump(tester, const Text('B').marginHorizontal(6));
      expect(
        _outerContainer(tester).margin,
        const EdgeInsets.symmetric(horizontal: 6),
      );

      await _pump(tester, const Text('C').marginVertical(3));
      expect(
        _outerContainer(tester).margin,
        const EdgeInsets.symmetric(vertical: 3),
      );
    });

    testWidgets('center wraps the child in a Mix Align modifier with unit '
        'factors', (tester) async {
      await _pump(tester, const Text('Centered').center());

      final align = tester.widget<Align>(find.byType(Align).last);
      expect(align.alignment, Alignment.center);
      expect(align.widthFactor, 1);
      expect(align.heightFactor, 1);
      expect(_outerContainer(tester).alignment, isNull);
    });

    testWidgets('alignment passes the given alignment to the Mix box', (
      tester,
    ) async {
      await _pump(
        tester,
        const Text('Aligned').alignment(Alignment.bottomLeft),
      );

      expect(_outerContainer(tester).alignment, Alignment.bottomLeft);
    });

    testWidgets('backgroundColor paints the Mix box decoration', (
      tester,
    ) async {
      await _pump(
        tester,
        const Text('Painted').backgroundColor(const Color(0xFFF7F2E8)),
      );

      expect(
        _outerContainer(tester).decoration,
        const BoxDecoration(color: Color(0xFFF7F2E8)),
      );
    });

    testWidgets('width, height and size constrain the Mix box', (tester) async {
      await _pump(tester, const Text('W').width(120));
      expect(
        _outerContainer(tester).constraints,
        BoxConstraints.tightFor(width: 120),
      );

      await _pump(tester, const Text('H').height(48));
      expect(
        _outerContainer(tester).constraints,
        BoxConstraints.tightFor(height: 48),
      );

      await _pump(tester, const Text('S').size(120, 48));
      expect(
        _outerContainer(tester).constraints,
        BoxConstraints.tightFor(width: 120, height: 48),
      );
    });

    testWidgets('borderRadius rounds the corners and clips the content', (
      tester,
    ) async {
      await _pump(tester, const Text('Rounded').borderRadius(12));

      final container = _outerContainer(tester);
      expect(
        container.decoration,
        BoxDecoration(borderRadius: BorderRadius.circular(12)),
      );
      expect(container.clipBehavior, Clip.antiAlias);
    });

    testWidgets('each call wraps one Mix box and never merges implicitly', (
      tester,
    ) async {
      await _pump(
        tester,
        const Text('Fombok')
            .padding(16)
            .backgroundColor(const Color(0xFFF7F2E8))
            .borderRadius(12),
      );

      final containers = tester
          .widgetList<Container>(find.byType(Container))
          .toList();
      expect(containers, hasLength(3));
      expect(
        containers[0].decoration,
        BoxDecoration(borderRadius: BorderRadius.circular(12)),
      );
      expect(
        containers[1].decoration,
        const BoxDecoration(color: Color(0xFFF7F2E8)),
      );
      expect(containers[2].padding, const EdgeInsets.all(16));
    });
  });
}
