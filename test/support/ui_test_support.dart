/// Shared pump helpers for the UI tests of the Fombok Flutter entrypoint.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/ui.dart';

/// Key of the leaf every layout assertion measures.
const Key leafKey = Key('fombok-test-leaf');

/// The leaf widget every layout assertion measures: a 50 by 20 box with
/// [leafKey].
const Widget testLeaf = SizedBox(key: leafKey, width: 50, height: 20);

/// Window size of the default test view of flutter_test, in logical pixels.
const Size testViewSize = Size(800, 600);

/// Pumps [child] as the top left corner of the test view, with no parent
/// layout in between, so every helper sizes itself to its content and every
/// expectation is stated in absolute logical pixels.
Future<void> pumpAtTopLeft(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Align(alignment: Alignment.topLeft, child: child),
    ),
  );
}

/// Pumps [child] as the whole content of the test view.
Future<void> pumpInWholeView(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    Directionality(textDirection: TextDirection.ltr, child: child),
  );
}

/// [testLeaf] typed as the plain `Widget` every Fombok helper is declared on.
///
/// It matters for `width` and `height`: on a literal `SizedBox` the Flutter
/// getters `SizedBox.width` and `SizedBox.height`, both `double?`, win over
/// the extension methods of the same name, so `SizedBox(...).width(120)` does
/// not compile. Through a `Widget` variable, which is how a chain reads in a
/// consumer screen, `leaf.width(120)` and `leaf.height(48)` resolve to the
/// Fombok helpers. `fombok_chaining_api_test.dart` pins both facts.
Widget get plainLeaf => testLeaf;

/// The rectangles of the outermost and of the innermost Mix box of the
/// rendered tree.
///
/// A chain `a.b.c` renders `c` as the outermost box, `b` around it and `a`
/// around the child, so `outermost` belongs to the last call of the chain and
/// `innermost` to the first. The names avoid `outer` and `inner` on purpose:
/// `package:fombok/ui.dart` re-exports Mix, whose extension on Widget declares
/// getters called `outer` and `inner`, and those win over the fields of a
/// record at every call site.
({Rect outermost, Rect innermost}) mixBoxRects(WidgetTester tester) {
  final boxes = tester.renderObjectList<RenderBox>(find.byType(Box)).toList();
  return (outermost: _rectOf(boxes.first), innermost: _rectOf(boxes.last));
}

Rect _rectOf(RenderBox box) => box.localToGlobal(Offset.zero) & box.size;
