import 'dart:io';

import 'package:fombok/fombok.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FombokPage', () {
    test('maps the real Spring Data Page fixture', () {
      final json = File(
        'test/fixtures/spring/page_users.json',
      ).readAsStringSync();
      final page = FombokPage<Map<String, dynamic>>.fromSpringJson(
        json,
        (item) => Map<String, dynamic>.from(item as Map),
      );
      expect(page.number, 0);
      expect(page.size, 2);
      expect(page.totalElements, 2);
      expect(page.totalPages, 1);
      expect(page.isFirst, isTrue);
      expect(page.isLast, isTrue);
      expect(page.itemCount, 2);
      expect(page.total, 2);
      expect(page.data, hasLength(2));
      expect(page.data.first['name'], 'Ada');
      expect(page.data.last['name'], 'Linus');
    });

    test('ignores pageable and sort as pass-through fields', () {
      final page = FombokPage<String>.fromSpringMap(
        {
          'content': ['a', 'b'],
          'totalElements': 5,
          'totalPages': 3,
          'number': 1,
          'size': 2,
          'pageable': {'pageNumber': 1, 'pageSize': 2},
          'sort': {'sorted': false, 'unsorted': true, 'empty': true},
        },
        (item) => item.toString(),
      );
      expect(page.data, ['a', 'b']);
      expect(page.total, 5);
      expect(page.number, 1);
      expect(page.totalPages, 3);
      expect(page.isFirst, isFalse);
      expect(page.isLast, isFalse);
    });

    test('computes totalPages when the payload omits it', () {
      final page = FombokPage<int>.fromSpringMap(
        {
          'content': [1, 2],
          'totalElements': 5,
          'size': 2,
        },
        (item) => item as int,
      );
      expect(page.totalPages, 3);
      expect(page.number, 0);
    });

    test('an empty page still exposes the list and the total', () {
      final page = FombokPage<String>.fromSpringMap(
        const <String, dynamic>{
          'content': <String>[],
          'totalElements': 0,
          'totalPages': 0,
          'number': 0,
          'size': 25,
        },
        (item) => item.toString(),
      );
      expect(page.data, isEmpty);
      expect(page.total, 0);
      expect(page.isLast, isTrue);
    });

    test('rejects a payload that is not a JSON object', () {
      expect(
        () => FombokPage<String>.fromSpringJson('[1,2]', (i) => i.toString()),
        throwsFormatException,
      );
    });

    test('decodes the content through a mapper', () {
      final json = File(
        'test/fixtures/spring/page_users.json',
      ).readAsStringSync();
      final page = FombokPage<int>.fromSpringJson(
        json,
        (item) => (item as Map).length,
      );
      expect(page.data, [4, 4]);
    });
  });
}
