/// Minimal example widget: a plain Flutter widget styled through the Fombok
/// chaining helpers over Mix (decisions 0027 and 0055).
///
/// The widget is ordinary Flutter with ordinary children; the chaining calls
/// build Mix stylers underneath and never express more than Mix can express.
library;

import 'package:flutter/widgets.dart';
import 'package:fombok/fombok_generated/fombok_chaining.dart';

/// A small card with a title and a message, styled by the Fombok chaining.
class ExampleStyleCard extends StatelessWidget {
  const ExampleStyleCard({
    super.key,
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  /// Institutional cream background (decision 0009 of Instituicao).
  static const Color background = Color(0xFFF7F2E8);

  /// Institutional wine, used by the title.
  static const Color titleColor = Color(0xFF4E1020);

  /// Institutional soft text, used by the message.
  static const Color messageColor = Color(0xFF68565B);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: titleColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          message,
          style: const TextStyle(fontSize: 14, color: messageColor),
        ),
      ],
    ).padding(16).backgroundColor(background).borderRadius(12);
  }
}
