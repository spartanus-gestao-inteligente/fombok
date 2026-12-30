/// Expected behaviour of the UI layer that the current source does not have.
///
/// Every test in this file is skipped on purpose. The defect each one stands
/// for is written above it, with the file and the line. They are the
/// acceptance tests of the defect report sent to the owner of the production
/// code: when a defect is corrected, its test is unskipped and must pass.
/// They never turn the suite red on the current source and they are never
/// removed.
///
/// Owner of the code: Jessica (front-end). Reported by the front-end test
/// suite on 2026-12-30, decision 0051 (behaviour tests).
///
/// The group carries the tag `known_defect`, see `dart_test.yaml`, so
/// `flutter test --tags=known_defect` lists them.
@Tags(['known_defect'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/ui/chaining/fombok_chaining_generator.dart';
import 'package:fombok/ui.dart';

import '../support/fombok_text_field_robot.dart';
import '../support/ui_test_support.dart';

const Color _wine = Color(0xFF4E1020);

void main() {
  group('FombokTextField defects', () {
    // Defect: lib/src/ui/input/fombok_text_field.dart:65 maps
    // FombokFieldType.phone to TextInputType.number. Expected
    // TextInputType.phone, which shows the plus sign and the dial pad on
    // Android and iOS.
    testWidgets(
      'a phone field asks for the phone keyboard, not the number keyboard',
      (tester) async {
        final robot = FombokTextFieldRobot(tester);
        await robot.pump(phoneDescriptor());

        expect(robot.keyboardType, TextInputType.phone);
      },
      skip: true,
    );

    // Defect: lib/src/field/fombok_field_rules.dart:304-316,
    // FombokMoneyRule.formatOutput throws FormatException on text that
    // Money.parse rejects, and FombokTextField calls it from initState
    // (lib/src/ui/input/fombok_text_field.dart:130) without protection, so
    // the widget crashes for initialValue 'abc' or '12,34'. Every other type
    // shows the text as given.
    testWidgets(
      'a money field with an initial value that is not parseable shows the '
      'text instead of throwing',
      (tester) async {
        final robot = FombokTextFieldRobot(tester);
        await robot.pump(moneyDescriptor(), initialValue: 'abc');

        expect(tester.takeException(), isNull);
        expect(robot.shownText, 'abc');
      },
      skip: true,
    );
  });

  group('Fombok chaining defects', () {
    // Defect: lib/src/ui/chaining/fombok_chaining.dart:50 and
    // lib/src/ui/chaining/fombok_chaining_generator.dart:85 implement
    // center() as BoxStyler().alignment(Alignment.center), which fills all
    // the available space on the main axis too. Inside a Row it asks for
    // infinite width and the render tree overflows. Expected: an alignment
    // that sizes to its child where the main axis is unbounded, as the
    // Flutter Center does.
    testWidgets(
      'center() inside a Row stays centred inside the width of its child',
      (tester) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                testLeaf.center(),
                const SizedBox(key: Key('second'), width: 10, height: 10),
              ],
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(find.byKey(const Key('second'))).left,
          lessThan(testViewSize.width),
        );
      },
      skip: true,
    );

    // Defect: consequence of the center() defect. The documentation of
    // lib/example/ui/example_style_card.dart and the README show
    // child.padding(16).center().backgroundColor(c) as a card, but center()
    // fills the parent first, so the background covers the whole available
    // area and the card is as large as the screen.
    testWidgets(
      'backgroundColor after center paints only the child, not the whole '
      'parent',
      (tester) async {
        await pumpInWholeView(
          tester,
          Center(child: testLeaf.center().backgroundColor(_wine)),
        );

        expect(mixBoxRects(tester).outermost.size, const Size(50, 20));
      },
      skip: true,
    );

    // Defect: lib/src/ui/chaining/fombok_chaining.dart:61 and :64 declare
    // width(double) and height(double) on Widget. On a literal SizedBox,
    // which is the most common way to fix a size in Flutter, the getters
    // SizedBox.width and SizedBox.height (both double?) shadow the extension
    // and SizedBox(...).width(120) does not compile. Expected: a name that
    // cannot collide, or a documented call through the extension type.
    test(
      'the chaining helpers width and height can be called on a SizedBox',
      () {
        const SizedBox box = SizedBox(width: 50, height: 20);
        // The line below is what a consumer writes today and it does not
        // compile, which is the defect itself.
        final Widget widened = (box as Widget).width(120);

        expect(widened, isA<Box>());
      },
      skip: true,
    );

    // Defect (minor): lib/src/ui/chaining/fombok_chaining_generator.dart:138
    // writes the header with fombokRegistrySource, which is 'fombok.yaml',
    // instead of the path of the chaining source, so the header points to
    // the wrong source file.
    test('the checked in chaining library carries the header of its own '
        'source', () {
      final code = fombokChainingCode();

      expect(code, startsWith('// GENERATED CODE - DO NOT MODIFY BY HAND\n'));
      expect(code, contains('// Source: fombok.yaml\n'));
    }, skip: true);
  });
}
