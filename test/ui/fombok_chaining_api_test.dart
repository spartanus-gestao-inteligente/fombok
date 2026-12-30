/// The public surface of the Fombok chaining helpers (decisions 0027 and
/// 0055): the extension on `Widget`, the list of helpers and the fidelity of
/// the checked in library to the generator that produces it.
///
/// The fact that `SizedBox(...).width(120)` does not compile is documented in
/// `fombok_widget_chaining_layout_test.dart` and reported to the owner of the
/// code; it cannot be asserted from a passing test.
library;

import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/builder/generated_file_header.dart'
    show fombokRegenerateCommand;
import 'package:fombok/src/ui/chaining/fombok_chaining_generator.dart';
import 'package:fombok/fombok_generated/fombok_chaining.dart';
import 'package:fombok/ui.dart';

import '../support/ui_test_support.dart';

/// Helper names in emission order, as the generated library declares them.
const List<String> expectedHelperNames = [
  'padding',
  'paddingHorizontal',
  'paddingVertical',
  'margin',
  'marginHorizontal',
  'marginVertical',
  'center',
  'alignment',
  'backgroundColor',
  'width',
  'height',
  'size',
  'borderRadius',
];

/// A `Widget` that is not a `SizedBox`, a `Text` or any other Flutter widget
/// that declares members of its own, so every helper below can be called the
/// way a consumer writes it, with no extension type spelled out.
Widget _box() => const ColoredBox(color: Color(0xFFFFFFFF));

/// Name of a helper, read from its signature, for example `padding` for
/// `Widget padding(double value)`.
String _nameOf(FombokChainingMethod method) =>
    RegExp(r'^Widget (\w+)\(').firstMatch(method.signature)!.group(1)!;

void main() {
  group('the extension is available from the UI entrypoint', () {
    test('package:fombok/ui.dart exports FombokWidgetChaining', () {
      final chaining = _box().padding(4);

      expect(chaining, isA<Widget>());
      expect(chaining, isA<Box>());
    });

    test('every helper compiles on a plain Widget and returns a Widget', () {
      final Widget child = _box();
      final built = <String, Widget>{
        'padding': child.padding(4),
        'paddingHorizontal': child.paddingHorizontal(4),
        'paddingVertical': child.paddingVertical(4),
        'margin': child.margin(4),
        'marginHorizontal': child.marginHorizontal(4),
        'marginVertical': child.marginVertical(4),
        'center': child.center(),
        'alignment': child.alignment(Alignment.bottomLeft),
        'backgroundColor': child.backgroundColor(const Color(0xFF4E1020)),
        'width': child.width(120),
        'height': child.height(48),
        'size': child.size(120, 48),
        'borderRadius': child.borderRadius(12),
      };

      expect(built.keys, expectedHelperNames);
      for (final entry in built.entries) {
        expect(entry.value, isA<Box>(), reason: entry.key);
      }
    });

    test('the helpers can be chained in any order and stay Widgets', () {
      final Widget result = _box()
          .padding(4)
          .center()
          .backgroundColor(const Color(0xFFF7F2E8))
          .margin(2)
          .alignment(Alignment.bottomRight)
          .borderRadius(6)
          .size(100, 40)
          .width(80)
          .height(30)
          .paddingHorizontal(1)
          .paddingVertical(1)
          .marginHorizontal(1)
          .marginVertical(1);

      expect(result, isA<Widget>());
    });

    test('the same helpers work on a Text, a Column and a custom widget', () {
      expect(const Text('a').padding(4), isA<Box>());
      expect(const Column().center(), isA<Box>());
      expect(_CustomLeaf().padding(4), isA<Box>());
      expect(plainLeaf.width(10), isA<Box>());
    });
  });

  group('the generated table', () {
    test('lists the thirteen helpers of decision 0027, in order', () {
      expect(fombokChainingMethods, hasLength(13));
      expect(fombokChainingMethods.map(_nameOf).toList(), expectedHelperNames);
    });

    test('every method returns a Widget and takes only simple parameters', () {
      for (final method in fombokChainingMethods) {
        expect(
          method.signature,
          startsWith('Widget '),
          reason: _nameOf(method),
        );
        expect(method.signature, matches(RegExp(r'^Widget \w+\((.*)\)$')));
        expect(method.documentation, endsWith('.'));
        expect(method.documentation, isNot(contains('\u2014')));
      }
    });

    test('every helper delegates to BoxStyler and returns a Mix Box', () {
      for (final method in fombokChainingMethods) {
        expect(
          method.expression,
          startsWith('BoxStyler()'),
          reason: _nameOf(method),
        );
        expect(
          method.expression,
          endsWith('.call(child: this)'),
          reason: _nameOf(method),
        );
        // It never expresses more than Mix itself can express (0027): one
        // styler, one call, nothing else.
        expect(
          ';'.allMatches(method.expression),
          isEmpty,
          reason: _nameOf(method),
        );
        expect(
          '('.allMatches(method.expression).length,
          greaterThanOrEqualTo(2),
        );
      }
    });

    testWidgets('each helper applies exactly one property of BoxStyler, read '
        'from the rendered tree', (tester) async {
      // Decision 0027: a helper "never expresses more than Mix itself can
      // express". The proof is not the text of the generated table, which
      // would only repeat the table, but the property Mix really applied when
      // the chain is rendered: one styler property per helper, and nothing
      // else set on the box.
      // Typed as Widget on purpose: on a literal SizedBox the Flutter getters
      // SizedBox.width and SizedBox.height hide the helpers of the same name,
      // which is the defect reported in fombok_known_defects_test.dart.
      const Widget leaf = SizedBox(width: 10, height: 10);
      const wine = Color(0xFF4E1020);
      Widget host(Widget child) => Directionality(
        textDirection: TextDirection.ltr,
        child: Align(alignment: Alignment.topLeft, child: child),
      );
      Container containerOf(WidgetTester tester) =>
          tester.widgetList<Container>(find.byType(Container)).last;

      Future<Container> render(Widget child) async {
        await tester.pumpWidget(host(child));
        return containerOf(tester);
      }

      final padded = await render(leaf.padding(8));
      expect(padded.padding, const EdgeInsets.all(8));
      expect(padded.margin, isNull);
      expect(padded.alignment, isNull);
      expect(padded.constraints, isNull);
      expect(padded.decoration, isNull);

      final paddedHorizontally = await render(leaf.paddingHorizontal(8));
      expect(
        paddedHorizontally.padding,
        const EdgeInsets.symmetric(horizontal: 8),
      );

      final paddedVertically = await render(leaf.paddingVertical(8));
      expect(paddedVertically.padding, const EdgeInsets.symmetric(vertical: 8));

      final margined = await render(leaf.margin(8));
      expect(margined.margin, const EdgeInsets.all(8));
      expect(margined.padding, isNull);
      expect(margined.decoration, isNull);

      final marginedHorizontally = await render(leaf.marginHorizontal(8));
      expect(
        marginedHorizontally.margin,
        const EdgeInsets.symmetric(horizontal: 8),
      );

      final marginedVertically = await render(leaf.marginVertical(8));
      expect(
        marginedVertically.margin,
        const EdgeInsets.symmetric(vertical: 8),
      );

      final centred = await render(leaf.center());
      // center wraps the box in a Mix Align modifier with unit factors, so
      // the box sizes to its child under loose constraints and fills the
      // parent under tight ones; the box itself sets no alignment.
      expect(centred.alignment, isNull);
      final align = tester.widget<Align>(find.byType(Align).last);
      expect(align.alignment, Alignment.center);
      expect(align.widthFactor, 1);
      expect(align.heightFactor, 1);
      expect(centred.padding, isNull);
      expect(centred.margin, isNull);

      final aligned = await render(leaf.alignment(Alignment.bottomRight));
      expect(aligned.alignment, Alignment.bottomRight);

      final painted = await render(leaf.backgroundColor(wine));
      expect(painted.decoration, const BoxDecoration(color: wine));
      expect(padded.decoration, isNull);
      expect(painted.padding, isNull);

      final rounded = await render(leaf.borderRadius(6));
      expect(
        (rounded.decoration! as BoxDecoration).borderRadius,
        BorderRadius.circular(6),
      );
      expect(rounded.clipBehavior, Clip.antiAlias);
      expect(rounded.padding, isNull);
      expect(rounded.margin, isNull);

      final widened = await render(leaf.width(120));
      expect(widened.constraints, BoxConstraints.tightFor(width: 120));
      expect(widened.decoration, isNull);

      final heightened = await render(leaf.height(48));
      expect(heightened.constraints, BoxConstraints.tightFor(height: 48));

      final sized = await render(leaf.size(120, 48));
      expect(
        sized.constraints,
        BoxConstraints.tightFor(width: 120, height: 48),
      );
      expect(sized.padding, isNull);
      expect(sized.alignment, isNull);

      expect(tester.takeException(), isNull);
    });

    test('the Mix import is the Fombok vendor path, never the Mix package', () {
      expect(fombokChainingMixImport, 'package:fombok/src/vendor/mix/mix.dart');
      expect(fombokChainingMixImport, isNot(contains("package:mix/")));
      expect(fombokChainingFlutterImport, 'package:flutter/widgets.dart');
    });
  });

  group('the generated source', () {
    final code = fombokChainingCode();

    test('is deterministic: two calls give the same text', () {
      expect(fombokChainingCode(), code);
    });

    test('carries the generated header of decision 0034', () {
      expect(code, startsWith('// GENERATED CODE - DO NOT MODIFY BY HAND\n'));
      expect(code, contains('// Source: $fombokChainingSource\n'));
      expect(
        code,
        contains(
          '// Generated by Fombok. Regenerate with: '
          '$fombokRegenerateCommand\n',
        ),
      );
      expect(
        code,
        contains('// Any manual edit to this file is lost on the next run.\n'),
      );
    });

    test('declares the library, the imports and the extension', () {
      expect(code, contains('\nlibrary;\n'));
      expect(
        code,
        contains(
          "import 'package:flutter/widgets.dart'\n"
          '    show Alignment, AlignmentGeometry, Clip, Color, Widget;\n',
        ),
      );
      expect(
        code,
        contains(
          "import 'package:fombok/src/vendor/mix/mix.dart'\n"
          '    show\n'
          '        BorderRadiusMix,\n'
          '        BoxStyler,\n'
          '        EdgeInsetsGeometryMix,\n'
          '        WidgetModifierConfig;\n',
        ),
      );
      expect(
        code,
        contains(
          '/// Chainable helpers on any widget, backed by Mix.\n'
          'extension FombokWidgetChaining on Widget {\n',
        ),
      );
      expect(code, endsWith('}\n'));
    });

    test('imports nothing but widgets and the vendored Mix', () {
      final imports = RegExp(
        r"^import '([^']+)'",
        multiLine: true,
      ).allMatches(code).map((m) => m.group(1)!).toList();
      expect(imports, [
        'package:flutter/widgets.dart',
        'package:fombok/src/vendor/mix/mix.dart',
      ]);
    });

    test('declares one documented method per entry of the table', () {
      final methodDeclarations = RegExp(
        r'^  Widget (\w+)\(',
        multiLine: true,
      ).allMatches(code).map((m) => m.group(1)!).toList();
      expect(methodDeclarations, expectedHelperNames);
      for (final method in fombokChainingMethods) {
        expect(
          code,
          contains('  ${method.signature} =>'),
          reason: _nameOf(method),
        );
      }
      // Fourteen doc lines: one for the extension and one per helper. The
      // `//\n` line of the generated header does not count.
      expect(
        code.split('\n').where((line) => line.trimLeft().startsWith('///')),
        hasLength(14),
      );
      for (final method in fombokChainingMethods) {
        expect(
          code,
          contains('  /// ${method.documentation}\n  ${method.signature} =>'),
          reason: _nameOf(method),
        );
      }
    });

    test('has no signature line and no em dash', () {
      expect(code, isNot(contains('\u2014')));
      expect(code.toLowerCase(), isNot(contains('generated by ai')));
      expect(code, isNot(contains('Co-authored-by')));
    });

    test('formats to a stable result and parses as valid Dart', () {
      expect(fombokChainingCode(), isNot(contains('\r')));
      expect(code.split('\n').every((line) => !line.endsWith(' ')), isTrue);
      expect(code, fombokChainingCode());
    });
  });

  group('the switch generate.mix', () {
    test('off returns nothing, which is the default of decision 0055', () {
      expect(fombokChainingLibrary(mixEnabled: false), isNull);
    });

    test('on returns the complete chaining library', () {
      final library = fombokChainingLibrary(mixEnabled: true);

      expect(library, isNotNull);
      expect(library, fombokChainingCode());
      expect(library, contains('extension FombokWidgetChaining on Widget'));
    });
  });

  group('the checked in chaining library', () {
    final checkedIn = File('lib/src/ui/chaining/fombok_chaining.dart')
        .readAsStringSync();

    test('is byte for byte the output of the generator', () {
      expect(checkedIn, fombokChainingCode());
    });

    test('carries the generated header of decision 0034', () {
      expect(
        checkedIn,
        startsWith('// GENERATED CODE - DO NOT MODIFY BY HAND\n'),
      );
      expect(checkedIn, contains('// Source: $fombokChainingSource\n'));
      expect(
        checkedIn,
        contains(
          '// Generated by Fombok. Regenerate with: '
          '$fombokRegenerateCommand\n',
        ),
      );
    });

    test('declares the same thirteen helpers as the table', () {
      final declared = RegExp(
        r'^  Widget (\w+)\(',
        multiLine: true,
      ).allMatches(checkedIn).map((m) => m.group(1)!).toList();
      expect(declared, expectedHelperNames);
    });

    test('imports only Flutter widgets and the vendored Mix', () {
      final imports = RegExp(
        r"^import '([^']+)'",
        multiLine: true,
      ).allMatches(checkedIn).map((m) => m.group(1)!).toList();
      expect(imports, [
        'package:flutter/widgets.dart',
        'package:fombok/src/vendor/mix/mix.dart',
      ]);
    });
  });
}

class _CustomLeaf extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SizedBox(width: 1, height: 1);
}
