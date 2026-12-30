import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/example/ui/example_style_card.dart';
import 'package:fombok/ui.dart';

void main() {
  group('ExampleStyleCard', () {
    testWidgets('renders the title and the message styled through Mix', (
      tester,
    ) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: ExampleStyleCard(title: 'Order', message: 'Ready to send'),
          ),
        ),
      );

      expect(find.text('Order'), findsOneWidget);
      expect(find.text('Ready to send'), findsOneWidget);
      expect(find.byType(Box), findsNWidgets(3));

      final containers = tester
          .widgetList<Container>(find.byType(Container))
          .toList();
      expect(
        containers[0].decoration,
        BoxDecoration(borderRadius: BorderRadius.circular(12)),
      );
      expect(
        containers[1].decoration,
        const BoxDecoration(color: ExampleStyleCard.background),
      );
      expect(containers[2].padding, const EdgeInsets.all(16));
    });
  });
}
