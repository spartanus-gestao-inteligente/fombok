/// Behaviour of every Fombok chaining helper over Mix (decisions 0027 and
/// 0055), measured on the rendered layout.
///
/// Layout model used throughout: [pumpAtTopLeft] puts the chain in the top
/// left corner of the test view, and [testLeaf] is a 50 by 20 box. A Mix box
/// with no padding, margin, alignment or size is exactly as large as its
/// child, so the baseline rectangle of the leaf and of every box is
/// `Rect.fromLTWH(0, 0, 50, 20)` and each helper has one observable effect:
///
/// - padding grows the box away from the child on the padded sides;
/// - margin, as measured, does the same;
/// - center fills the parent when the constraints are tight and shrinks to its
///   child when they are loose, then places the child in the middle;
/// - alignment fills the whole parent and places the child in it;
/// - backgroundColor and borderRadius paint the box and change no layout;
/// - width, height and size constrain the box, and so the child when the
///   child follows the constraints.
///
/// The helper closest to the child is the innermost box, so in
/// `child.padding(8).backgroundColor(c)` the background is the outer box and
/// paints the padding too. `mixBoxRects` returns the outermost and the
/// innermost box of the rendered tree. The expectations are written as
/// `Rect.fromLTRB`, with the edges as measured, so they read as what the
/// renderer reports and never depend on how `Rect.fromLTWH` rounds.
///
/// `.width()` and `.height()` are hidden by the Flutter getters `SizedBox.width`
/// and `SizedBox.height` on a literal `SizedBox`; every layout test below uses
/// [plainLeaf], which is typed as `Widget`. See `fombok_known_defects_test.dart`
/// and the README for the documented call.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/fombok_generated/fombok_chaining.dart';
import 'package:fombok/ui.dart';

import '../support/ui_test_support.dart';

const Color _wine = Color(0xFF4E1020);
const Color _cream = Color(0xFFF7F2E8);
const Rect _baseline = Rect.fromLTWH(0, 0, 50, 20);

List<Container> _containers(WidgetTester tester) =>
    tester.widgetList<Container>(find.byType(Container)).toList();

Rect _leafRect(WidgetTester tester) => tester.getRect(find.byKey(leafKey));

void main() {
  group('baseline', () {
    testWidgets('the leaf alone sits at the origin with its own size', (
      tester,
    ) async {
      await pumpAtTopLeft(tester, testLeaf);

      expect(_leafRect(tester), _baseline);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a Mix box with an empty style is as large as its child', (
      tester,
    ) async {
      await pumpAtTopLeft(tester, testLeaf.backgroundColor(_cream));

      expect(mixBoxRects(tester).innermost, _baseline);
    });
  });

  group('padding helpers', () {
    testWidgets('padding leaves the child in place and grows the box on '
        'every side', (tester) async {
      await pumpAtTopLeft(tester, testLeaf.padding(16));

      expect(_leafRect(tester), const Rect.fromLTWH(16, 16, 50, 20));
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 82, 52));
      expect(_containers(tester).single.padding, const EdgeInsets.all(16));
    });

    testWidgets('paddingHorizontal grows the box on the left and the right '
        'only', (tester) async {
      await pumpAtTopLeft(tester, testLeaf.paddingHorizontal(10));

      expect(_leafRect(tester), const Rect.fromLTWH(10, 0, 50, 20));
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 70, 20));
      expect(
        _containers(tester).single.padding,
        const EdgeInsets.symmetric(horizontal: 10),
      );
    });

    testWidgets('paddingVertical grows the box on the top and the bottom '
        'only', (tester) async {
      await pumpAtTopLeft(tester, testLeaf.paddingVertical(6));

      expect(_leafRect(tester), const Rect.fromLTWH(0, 6, 50, 20));
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 50, 32));
      expect(
        _containers(tester).single.padding,
        const EdgeInsets.symmetric(vertical: 6),
      );
    });

    testWidgets('padding zero changes nothing', (tester) async {
      await pumpAtTopLeft(tester, testLeaf.padding(0));

      expect(_leafRect(tester), _baseline);
      expect(mixBoxRects(tester).outermost, _baseline);
      expect(_containers(tester).single.padding, EdgeInsets.zero);
    });

    testWidgets('fractional padding lands on fractional edges', (tester) async {
      // Geometry only, on purpose: pixel seams at a fractional device pixel
      // ratio need DPR 2 and a golden.
      await pumpAtTopLeft(tester, testLeaf.padding(4.5));

      expect(_leafRect(tester), const Rect.fromLTWH(4.5, 4.5, 50, 20));
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 59, 29));
    });

    testWidgets('a negative padding is refused by the framework', (
      tester,
    ) async {
      await pumpAtTopLeft(tester, testLeaf.padding(-1));

      expect(tester.takeException(), isA<AssertionError>());
    });
  });

  group('margin helpers', () {
    // The doc comment of the helper says "Adds a margin on every side of
    // this widget". Measured, it behaves like padding: the margin is part of
    // the box the helper returns, so the outer box grows and the child moves
    // by the same amount. It is not asserted here whether that is intended;
    // the geometry is.
    testWidgets('margin leaves the child in place and grows the box on every '
        'side', (tester) async {
      await pumpAtTopLeft(tester, testLeaf.margin(8));

      expect(_leafRect(tester), const Rect.fromLTWH(8, 8, 50, 20));
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 66, 36));
      expect(_containers(tester).single.margin, const EdgeInsets.all(8));
    });

    testWidgets('marginHorizontal grows the box on the left and the right '
        'only', (tester) async {
      await pumpAtTopLeft(tester, testLeaf.marginHorizontal(12));

      expect(_leafRect(tester), const Rect.fromLTWH(12, 0, 50, 20));
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 74, 20));
      expect(
        _containers(tester).single.margin,
        const EdgeInsets.symmetric(horizontal: 12),
      );
    });

    testWidgets('marginVertical grows the box on the top and the bottom '
        'only', (tester) async {
      await pumpAtTopLeft(tester, testLeaf.marginVertical(7));

      expect(_leafRect(tester), const Rect.fromLTWH(0, 7, 50, 20));
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 50, 34));
      expect(
        _containers(tester).single.margin,
        const EdgeInsets.symmetric(vertical: 7),
      );
    });

    testWidgets('margin zero changes nothing', (tester) async {
      await pumpAtTopLeft(tester, testLeaf.margin(0));

      expect(_leafRect(tester), _baseline);
      expect(mixBoxRects(tester).outermost, _baseline);
      expect(_containers(tester).single.margin, EdgeInsets.zero);
    });

    testWidgets('margin and padding of the same value give the same layout '
        'when chained', (tester) async {
      // The local variable is not called `when`: package:fombok/ui.dart
      // re-exports a Mix extension on Object? that declares `when`, and that
      // call wins over a getter or a field of that name.
      await pumpAtTopLeft(tester, testLeaf.margin(8).padding(8));
      final layoutWithInnerMargin = (
        leaf: _leafRect(tester),
        boxes: mixBoxRects(tester),
      );

      await pumpAtTopLeft(tester, testLeaf.padding(8).margin(8));

      expect(layoutWithInnerMargin.leaf, const Rect.fromLTWH(16, 16, 50, 20));
      expect(
        layoutWithInnerMargin.boxes.outermost,
        const Rect.fromLTWH(0, 0, 82, 52),
      );
      expect(
        layoutWithInnerMargin.boxes.innermost,
        const Rect.fromLTRB(8, 8, 74, 44),
      );

      // The innermost box is the one the first call built, around the child.
      expect(_leafRect(tester), layoutWithInnerMargin.leaf);
      expect(
        mixBoxRects(tester).outermost,
        layoutWithInnerMargin.boxes.outermost,
      );
      expect(
        mixBoxRects(tester).innermost,
        layoutWithInnerMargin.boxes.innermost,
      );
    });

    testWidgets('a margin inside a Row is part of the width of the child', (
      tester,
    ) async {
      // Unlike a Flutter Container with a margin, the helper does not leave
      // the next sibling where it was: the margin is inside the box of the
      // child. Reported to the owner of the code.
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              testLeaf.margin(5),
              const SizedBox(key: Key('second'), width: 10, height: 10),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(_leafRect(tester), const Rect.fromLTWH(5, 5, 50, 20));
      expect(
        tester.getRect(find.byKey(const Key('second'))),
        const Rect.fromLTWH(60, 0, 10, 10),
      );
    });
  });

  group('alignment helpers', () {
    testWidgets('center fills the whole parent and puts the child in the '
        'middle of it', (tester) async {
      await pumpInWholeView(tester, testLeaf.center());

      expect(mixBoxRects(tester).outermost, Offset.zero & testViewSize);
      expect(_leafRect(tester), const Rect.fromLTWH(375, 290, 50, 20));
      expect(_containers(tester).single.alignment, isNull);
      final align = tester.widget<Align>(find.byType(Align).last);
      expect(align.alignment, Alignment.center);
      expect(align.widthFactor, 1);
      expect(align.heightFactor, 1);
    });

    testWidgets('center shrinks to the child when the parent gives it loose '
        'constraints', (tester) async {
      await pumpAtTopLeft(tester, testLeaf.center());

      expect(mixBoxRects(tester).outermost, _baseline);
      expect(_leafRect(tester), _baseline);
    });

    testWidgets('alignment places the child at the given alignment', (
      tester,
    ) async {
      await pumpInWholeView(tester, testLeaf.alignment(Alignment.topLeft));
      expect(_leafRect(tester), const Rect.fromLTWH(0, 0, 50, 20));

      await pumpInWholeView(tester, testLeaf.alignment(Alignment.bottomRight));
      expect(_leafRect(tester), const Rect.fromLTWH(750, 580, 50, 20));

      await pumpInWholeView(tester, testLeaf.alignment(Alignment.centerRight));
      expect(_leafRect(tester), const Rect.fromLTWH(750, 290, 50, 20));
      expect(_containers(tester).single.alignment, Alignment.centerRight);
    });

    testWidgets('alignment(Alignment.center) is the same layout as center()', (
      tester,
    ) async {
      await pumpInWholeView(tester, testLeaf.center());
      final centered = _leafRect(tester);

      await pumpInWholeView(tester, testLeaf.alignment(Alignment.center));

      expect(_leafRect(tester), centered);
    });

    testWidgets('alignment with a text direction aware value is accepted', (
      tester,
    ) async {
      await pumpInWholeView(
        tester,
        testLeaf.alignment(AlignmentDirectional.topEnd),
      );

      expect(tester.takeException(), isNull);
      expect(_leafRect(tester), const Rect.fromLTWH(750, 0, 50, 20));
    });

    testWidgets('center lets the child keep its own size', (tester) async {
      await pumpInWholeView(tester, testLeaf.center());

      expect(tester.getSize(find.byKey(leafKey)), const Size(50, 20));
    });
  });

  group('size helpers', () {
    testWidgets('width fixes the width and leaves the height to the child', (
      tester,
    ) async {
      await pumpAtTopLeft(tester, plainLeaf.width(120));

      expect(_leafRect(tester), const Rect.fromLTWH(0, 0, 120, 20));
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 120, 20));
      expect(
        _containers(tester).single.constraints,
        BoxConstraints.tightFor(width: 120),
      );
    });

    testWidgets('height fixes the height and leaves the width to the child', (
      tester,
    ) async {
      await pumpAtTopLeft(tester, plainLeaf.height(48));

      expect(_leafRect(tester), const Rect.fromLTWH(0, 0, 50, 48));
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 50, 48));
      expect(
        _containers(tester).single.constraints,
        BoxConstraints.tightFor(height: 48),
      );
    });

    testWidgets('size fixes the width and the height', (tester) async {
      await pumpAtTopLeft(tester, plainLeaf.size(120, 48));

      expect(_leafRect(tester), const Rect.fromLTWH(0, 0, 120, 48));
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 120, 48));
      expect(
        _containers(tester).single.constraints,
        BoxConstraints.tightFor(width: 120, height: 48),
      );
    });

    testWidgets('a fixed size is a tight constraint, whatever the child '
        'asks for', (tester) async {
      await pumpAtTopLeft(tester, plainLeaf.size(20, 10));

      expect(_leafRect(tester), const Rect.fromLTWH(0, 0, 20, 10));
    });

    testWidgets('size composes with padding and backgroundColor', (
      tester,
    ) async {
      await pumpAtTopLeft(
        tester,
        plainLeaf.size(100, 40).padding(10).backgroundColor(_wine),
      );

      // The size constrains the innermost box, the padding grows it by 10 on
      // every side and the background paints the result.
      expect(
        mixBoxRects(tester).innermost,
        const Rect.fromLTWH(10, 10, 100, 40),
      );
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 120, 60));
      expect(_leafRect(tester), const Rect.fromLTWH(10, 10, 100, 40));
    });
  });

  group('painting helpers', () {
    testWidgets('backgroundColor paints the area of the box and changes no '
        'layout', (tester) async {
      await pumpAtTopLeft(tester, testLeaf.backgroundColor(_wine));

      expect(mixBoxRects(tester).outermost, _baseline);
      expect(_leafRect(tester), _baseline);
      expect(
        _containers(tester).single.decoration,
        const BoxDecoration(color: _wine),
      );
    });

    testWidgets('padding then backgroundColor paints the padding too', (
      tester,
    ) async {
      await pumpAtTopLeft(tester, testLeaf.padding(16).backgroundColor(_wine));

      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 82, 52));
      expect(_leafRect(tester), const Rect.fromLTWH(16, 16, 50, 20));
      expect(
        _containers(tester).first.decoration,
        const BoxDecoration(color: _wine),
      );
    });

    testWidgets('backgroundColor then padding paints the content only', (
      tester,
    ) async {
      await pumpAtTopLeft(tester, testLeaf.backgroundColor(_wine).padding(16));

      // The background is the innermost box, so it is as large as the child
      // and the padding sits outside it.
      expect(
        mixBoxRects(tester).innermost,
        const Rect.fromLTWH(16, 16, 50, 20),
      );
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 82, 52));
      expect(_leafRect(tester), const Rect.fromLTWH(16, 16, 50, 20));
    });

    testWidgets('borderRadius rounds the four corners and clips the content', (
      tester,
    ) async {
      await pumpAtTopLeft(tester, testLeaf.borderRadius(12));

      final container = _containers(tester).single;
      expect(
        container.decoration,
        BoxDecoration(borderRadius: BorderRadius.circular(12)),
      );
      expect(container.clipBehavior, Clip.antiAlias);
      expect(mixBoxRects(tester).outermost, _baseline);
    });

    testWidgets('the clip path of borderRadius is really there', (
      tester,
    ) async {
      await pumpAtTopLeft(tester, testLeaf.borderRadius(12));

      expect(find.byType(ClipPath), findsOneWidget);
    });

    testWidgets('borderRadius then backgroundColor keeps both decorations '
        'and rounds the painted box', (tester) async {
      await pumpAtTopLeft(
        tester,
        testLeaf.borderRadius(12).backgroundColor(_wine),
      );

      final containers = _containers(tester);
      expect(containers, hasLength(2));
      expect(containers.first.decoration, const BoxDecoration(color: _wine));
      expect(
        (containers.last.decoration! as BoxDecoration).borderRadius,
        BorderRadius.circular(12),
      );
      expect(mixBoxRects(tester).outermost, _baseline);
    });
  });

  group('chaining several helpers', () {
    testWidgets('each call adds one Mix box, the last call is the outermost '
        'box', (tester) async {
      await pumpAtTopLeft(
        tester,
        testLeaf.padding(8).backgroundColor(_cream).margin(4).center(),
      );

      final containers = _containers(tester);
      expect(containers, hasLength(4));
      expect(containers[0].alignment, isNull);
      final align = tester.widget<Align>(find.byType(Align).last);
      expect(align.alignment, Alignment.center);
      expect(align.widthFactor, 1);
      expect(align.heightFactor, 1);
      expect(containers[1].margin, const EdgeInsets.all(4));
      expect(containers[2].decoration, const BoxDecoration(color: _cream));
      expect(containers[3].padding, const EdgeInsets.all(8));
      expect(find.byType(Box), findsNWidgets(4));
    });

    testWidgets('padding then margin moves the child by the sum', (
      tester,
    ) async {
      await pumpAtTopLeft(tester, testLeaf.padding(8).margin(4));

      expect(_leafRect(tester), const Rect.fromLTWH(12, 12, 50, 20));
      expect(mixBoxRects(tester).innermost, const Rect.fromLTRB(4, 4, 70, 40));
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 74, 44));
    });

    testWidgets('the order of two helpers changes what is painted', (
      tester,
    ) async {
      await pumpAtTopLeft(
        tester,
        testLeaf.padding(8).backgroundColor(_wine).margin(4),
      );
      final paintedInsideMargin = mixBoxRects(tester);
      final childInsideMargin = _leafRect(tester);

      await pumpAtTopLeft(
        tester,
        testLeaf.padding(8).margin(4).backgroundColor(_wine),
      );

      expect(childInsideMargin, const Rect.fromLTWH(12, 12, 50, 20));
      expect(_leafRect(tester), childInsideMargin);
      expect(paintedInsideMargin.innermost, const Rect.fromLTWH(4, 4, 66, 36));
      expect(mixBoxRects(tester).innermost, paintedInsideMargin.innermost);
      // Same boxes in both orders; the difference is which one carries the
      // background, which the two tests above pin down.
      expect(mixBoxRects(tester).outermost, paintedInsideMargin.outermost);
    });

    testWidgets('the documented order child.padding.center.backgroundColor '
        'gives a card sized box around the child', (tester) async {
      // The card example of the README uses exactly this shape: center()
      // shrinks to the padded child, so the background paints the card and
      // not the whole parent.
      await pumpAtTopLeft(
        tester,
        testLeaf.padding(16).center().backgroundColor(_cream),
      );

      expect(_leafRect(tester), const Rect.fromLTWH(16, 16, 50, 20));
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 82, 52));
      expect(tester.takeException(), isNull);
    });

    testWidgets('works inside the layouts of an ordinary Flutter screen', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              testLeaf.padding(10),
              const SizedBox(key: Key('second'), width: 10, height: 10),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(_leafRect(tester), const Rect.fromLTWH(10, 10, 50, 20));
      expect(
        tester.getRect(find.byKey(const Key('second'))),
        const Rect.fromLTWH(0, 40, 10, 10),
      );
    });

    testWidgets('backgroundColor in a Row wraps its content and the next '
        'sibling starts after it', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              testLeaf.padding(8).backgroundColor(_wine),
              const SizedBox(key: Key('second'), width: 10, height: 10),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(_leafRect(tester), const Rect.fromLTWH(8, 8, 50, 20));
      expect(mixBoxRects(tester).outermost, const Rect.fromLTWH(0, 0, 66, 36));
      expect(
        tester.getRect(find.byKey(const Key('second'))),
        const Rect.fromLTWH(66, 0, 10, 10),
      );
    });

    testWidgets('the same chain can be mounted twice', (tester) async {
      final chain = testLeaf.padding(6).backgroundColor(_cream);

      await pumpInWholeView(tester, Column(children: [chain, chain]));

      expect(find.byKey(leafKey), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  });

  group('the child is kept untouched', () {
    testWidgets('the very same widget instance is the leaf of the chain', (
      tester,
    ) async {
      const child = Text('Fombok', key: leafKey);
      final chained = child.padding(4).center().backgroundColor(_cream);

      expect(_leafOfChain(chained), same(child));
    });

    testWidgets('every helper returns a Mix Box that holds the child, '
        'whatever was applied before it', (tester) async {
      const child = Text('Fombok', key: leafKey);
      final chain = <String, Widget>{
        'padding': child.padding(4),
        'paddingHorizontal': child.paddingHorizontal(4),
        'paddingVertical': child.paddingVertical(4),
        'margin': child.margin(4),
        'marginHorizontal': child.marginHorizontal(4),
        'marginVertical': child.marginVertical(4),
        'center': child.center(),
        'alignment': child.alignment(Alignment.bottomLeft),
        'backgroundColor': child.backgroundColor(_cream),
        'size': child.size(10, 10),
        'borderRadius': child.borderRadius(4),
      };

      for (final entry in chain.entries) {
        expect(entry.value, isA<Box>(), reason: entry.key);
        expect(
          _leafOfChain(entry.value),
          same(child),
          reason: '${entry.key} dropped or replaced the child',
        );
      }
    });

    testWidgets('the helpers never return null nor the child itself', (
      tester,
    ) async {
      final chained = testLeaf.padding(4);

      expect(identical(chained, testLeaf), isFalse);
      expect(chained, isA<Box>());
    });
  });

  group('semantics and rendering', () {
    testWidgets('a chained widget keeps its label in the semantics tree', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpAtTopLeft(
        tester,
        Semantics(
          label: 'Customer name',
          child: const Text('Ada'),
        ).padding(8).backgroundColor(_cream),
      );

      expect(find.text('Ada'), findsOneWidget);
      final node = tester.getSemantics(find.text('Ada'));
      expect(node.label, contains('Customer name'));
      expect(node.label, contains('Ada'));
      semantics.dispose();
    });

    testWidgets('every Mix box is laid out and painted without errors', (
      tester,
    ) async {
      await pumpAtTopLeft(
        tester,
        testLeaf
            .padding(12)
            .margin(4)
            .center()
            .backgroundColor(_cream)
            .borderRadius(8),
      );

      expect(tester.takeException(), isNull);
      final boxes = tester.renderObjectList<RenderBox>(find.byType(Box));
      expect(boxes, isNotEmpty);
      for (final box in boxes) {
        expect(box.hasSize, isTrue);
      }
    });
  });
}

/// Walks down single child wrappers until it finds the leaf of a chain.
Widget _leafOfChain(Widget widget) {
  var current = widget;
  while (current is Box) {
    current = current.child!;
  }
  return current;
}
