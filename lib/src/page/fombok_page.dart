/// The Spring Data `Page` envelope (decision 0042, details 0009 and 0022).
///
/// A Spring Data `Page` is an envelope, not a list: `content`, `totalElements`,
/// `totalPages`, `number` and `size`, plus the pass-through fields `pageable`
/// and `sort`. The envelope exposes a `data` getter returning the plain list
/// and a `total` getter, so user code reads the list in one line while the
/// paging metadata stays available.
library;

import 'dart:convert' show jsonDecode;

/// One page of a Spring Data `Page` response.
///
/// Reads the five contract fields (`content`, `totalElements`, `totalPages`,
/// `number` and `size`) and exposes [data] as the plain list and [total] as
/// the item count, so user code reads the list in one line while the paging
/// metadata stays available.
class FombokPage<T> {
  /// Creates a page from its five contract fields.
  ///
  /// [content] is the list of items of this page, [totalElements] the count
  /// across every page, [totalPages] the number of pages, [number] the
  /// zero-based page index and [size] the requested page size.
  const FombokPage({
    required this.content,
    required this.totalElements,
    required this.totalPages,
    required this.number,
    required this.size,
  });

  /// Reads a decoded Spring Data `Page` map, decoding each item with
  /// [decodeItem].
  ///
  /// [map] is the decoded JSON object. `pageable` and `sort` are pass-through
  /// fields and are ignored here; the envelope keeps only the five contract
  /// fields. A missing `totalPages` is computed from [totalElements] and
  /// [size].
  factory FombokPage.fromSpringMap(
    Map<String, dynamic> map,
    T Function(Object?) decodeItem,
  ) {
    final rawContent = map['content'];
    final content = <T>[
      if (rawContent is List)
        for (final item in rawContent) decodeItem(item),
    ];
    final totalElements = _intOf(map['totalElements']) ?? content.length;
    final size = _intOf(map['size']) ?? content.length;
    final number = _intOf(map['number']) ?? 0;
    final reportedPages = _intOf(map['totalPages']);
    final totalPages = reportedPages ?? _pagesFor(totalElements, size);
    return FombokPage<T>(
      content: List<T>.unmodifiable(content),
      totalElements: totalElements,
      totalPages: totalPages,
      number: number,
      size: size,
    );
  }

  /// Reads a decoded map with a model decoder, the shape the Fombok HTTP
  /// client generator emits when it calls `Page<T>.fromJson(map, mapper)` for
  /// a generic argument factory.
  ///
  /// Same contract as [fromSpringMap].
  factory FombokPage.fromJson(
    Map<String, dynamic> map,
    T Function(Object?) decodeItem,
  ) => FombokPage<T>.fromSpringMap(map, decodeItem);

  /// Reads a JSON string of a Spring Data `Page`.
  ///
  /// [json] must decode to a JSON object; [decodeItem] decodes each content
  /// item. Throws a [FormatException] when the payload is not an object.
  factory FombokPage.fromSpringJson(
    String json,
    T Function(Object?) decodeItem,
  ) {
    final dynamic decoded = jsonDecode(json);
    if (decoded is! Map) {
      throw const FormatException(
        'A Spring Page payload must be a JSON object.',
      );
    }
    return FombokPage.fromSpringMap(
      Map<String, dynamic>.from(decoded),
      decodeItem,
    );
  }

  static int? _intOf(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  static int _pagesFor(int total, int size) {
    if (size <= 0 || total <= 0) {
      return 0;
    }
    return (total + size - 1) ~/ size;
  }

  /// The items of this page.
  final List<T> content;

  /// Total number of items across every page, the `totalElements` field.
  final int totalElements;

  /// Total number of pages, the `totalPages` field.
  final int totalPages;

  /// Zero-based page index, the `number` field.
  final int number;

  /// Page size requested, the `size` field.
  final int size;

  /// The plain list to consume in one line (decision 0042).
  List<T> get data => content;

  /// The total count of items, the `totalElements` field spelled short.
  int get total => totalElements;

  /// Whether this is the first page.
  bool get isFirst => number == 0;

  /// Whether this is the last page.
  bool get isLast => totalPages == 0 || number + 1 >= totalPages;

  /// Number of items in this page.
  int get itemCount => content.length;

  /// Readable summary with the page index, size, item count and totals.
  @override
  String toString() =>
      'FombokPage(number: $number, size: $size, itemCount: $itemCount, '
      'totalElements: $totalElements, totalPages: $totalPages)';
}
