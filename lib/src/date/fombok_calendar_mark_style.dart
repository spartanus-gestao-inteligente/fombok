/// Visual language of the graphic calendar navigation arrows and selected
/// marks (decision 0089, replacing decision 0088).
///
/// The annotation parameter `calendarMarkStyle` accepts the [wireName] of
/// each value. When omitted the calendar uses [ring], the default style; the
/// other three are selectable. Each value matches the arrow drawing and the
/// outline of the selected day, month and year.
enum FombokCalendarMarkStyle {
  /// Double chevrons inside a thin ring; selected day is a thin ring and
  /// selected month/year a thin rounded rectangle (`ring`). Default.
  ring('ring'),

  /// Two chevrons; selected day is two concentric circles and selected
  /// month/year two concentric rounded rectangles (`double`).
  double('double'),

  /// Thick chevron; selected day is a thick circle and selected month/year a
  /// thick rounded rectangle (`bold`).
  bold('bold'),

  /// Filled triangle; selected day is a diamond and selected month/year a
  /// diamond around the text (`sharp`).
  sharp('sharp');

  const FombokCalendarMarkStyle(this.wireName);

  /// Name accepted in the annotation and emitted to the generated descriptor.
  final String wireName;

  /// Default style when `calendarMarkStyle` is omitted.
  static const FombokCalendarMarkStyle defaultStyle = ring;

  /// Parses a mark style name case-insensitively; returns null when the name
  /// is outside the closed set.
  static FombokCalendarMarkStyle? tryParse(String? value) {
    final normalised = (value ?? '').trim().toLowerCase();
    if (normalised.isEmpty) {
      return null;
    }
    for (final style in FombokCalendarMarkStyle.values) {
      if (style.wireName.toLowerCase() == normalised) {
        return style;
      }
    }
    return null;
  }
}
