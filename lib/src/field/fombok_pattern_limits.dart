/// Limits of the `@Pattern` constraint (Bean Validation family, decision 0033).
///
/// The pattern is compiled once and its size is bounded at generation time;
/// the text checked against it is also bounded, so a hostile payload cannot
/// feed an unbounded backtracking expression.
library;

/// Longest regular expression accepted on a `@Pattern` annotation.
const int fombokMaxPatternLength = 512;

/// Longest text checked against a `@Pattern` constraint.
const int fombokMaxPatternTextLength = 4096;
