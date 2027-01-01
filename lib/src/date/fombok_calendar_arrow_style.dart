/// Arrow drawing styles of the graphic calendar navigation buttons
/// (decision 0088).
///
/// The annotation parameter `calendarArrowStyle` accepts the [wireName] of
/// each value. When omitted the calendar draws [double], which is the default
/// style; the other three are selectable.
enum FombokCalendarArrowStyle {
  /// Chevron cheio, espesso, com peso (`chevronBold`).
  chevronBold('chevronBold'),

  /// Triângulo cheio de cantos suavizados (`triangle`).
  triangle('triangle'),

  /// Chevron dentro de um anel fino (`circled`).
  circled('circled'),

  /// Dois chevrons iguais em fila (`double`); the default style.
  double('double');

  const FombokCalendarArrowStyle(this.wireName);

  /// Name accepted in the annotation and emitted to the generated descriptor.
  final String wireName;

  /// Default style when `calendarArrowStyle` is omitted.
  static const FombokCalendarArrowStyle defaultStyle = double;

  /// Parses a style name case-insensitively; returns null when the name is
  /// outside the closed set.
  static FombokCalendarArrowStyle? tryParse(String? value) {
    final normalised = (value ?? '').trim().toLowerCase();
    if (normalised.isEmpty) {
      return null;
    }
    for (final style in FombokCalendarArrowStyle.values) {
      if (style.wireName.toLowerCase() == normalised) {
        return style;
      }
    }
    return null;
  }
}
