/// The Spring Data `Page` contract of the generated data layer (decision 0042).
///
/// Decision 0042 fixes the envelope: a generated `Page<T>` matches Spring Data
/// `Page`, reading `content`, `totalElements`, `totalPages`, `number` and
/// `size`, ignoring `pageable` and `sort` as pass through fields, and exposing
/// a `data` getter returning a plain `List<T>` plus the `total`. Decision 0042
/// also asks for a sample back end contract under `test/fixtures/spring/` with
/// real Spring Boot JSON for each contract, so these tests read the real
/// payloads of `order_page.json`, `empty_page.json` and `customer_response.json`
/// instead of hand built maps.
library;

import 'dart:convert';

import 'package:fombok/example/order_model.dart';
import 'package:fombok/fombok.dart';
import 'package:fombok/fombok_generated/fombok_registry.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/project_paths.dart';

/// Reads one Spring payload of the fixtures folder as a decoded map.
Map<String, dynamic> springPayload(String name) => Map<String, dynamic>.from(
  jsonDecode(readProjectFile('$springFixtureFolder/$name')) as Map,
);

/// Reads one Spring payload of the fixtures folder as raw JSON text.
String springJson(String name) => readProjectFile('$springFixtureFolder/$name');

void main() {
  group('the Page alias of the public entrypoint (0042)', () {
    test('Page is the FombokPage envelope', () {
      // The alias exists so a Spring developer writes the type he already
      // knows. It is the same class, not a second envelope.
      final Page<String> page = FombokPage<String>.fromSpringMap(
        <String, dynamic>{
          'content': <String>['a'],
        },
        (item) => item.toString(),
      );
      expect(page, isA<FombokPage<String>>());
      expect(page.data, <String>['a']);
    });
  });

  group('FombokPage against the real Spring order page', () {
    test('decodes the envelope and every order of the page', () {
      final page = FombokPage<Order>.fromSpringJson(
        springJson('order_page.json'),
        (item) => OrderMapper.fromMap(Map<String, dynamic>.from(item as Map)),
      );

      expect(page.number, 0);
      expect(page.size, 2);
      expect(page.totalElements, 5);
      expect(page.totalPages, 3);
      expect(page.total, 5);
      expect(page.itemCount, 2);
      expect(page.isFirst, isTrue);
      expect(page.isLast, isFalse);
      expect(page.data, isA<List<Order>>());
      expect(page.data, hasLength(2));
    });

    test('the items carry the enum, money and date contracts', () {
      final page = FombokPage<Order>.fromSpringJson(
        springJson('order_page.json'),
        (item) => OrderMapper.fromMap(Map<String, dynamic>.from(item as Map)),
      );

      final first = page.data.first;
      expect(first.id, 'o-1');
      expect(
        first.status,
        PaymentStatus.pendingPayment,
        reason: 'The UPPER_SNAKE wire value of Spring must parse.',
      );
      expect(
        first.standing,
        CustomerStanding.active,
        reason: 'The Jackson title case "Active" must parse.',
      );
      expect(first.total!.minorUnits, BigInt.from(19990));
      expect(first.total!.toWireString(), '199.90');
      expect(first.createdAt, FombokLocalDate.parse('2026-12-29'));

      final second = page.data.last;
      expect(second.id, 'o-2');
      expect(
        second.status,
        PaymentStatus.fombokUnknown,
        reason: 'A value the back end added later must never throw (0041).',
      );
      expect(
        second.standing,
        CustomerStanding.blocked,
        reason: 'The lower case wire value must parse.',
      );
      expect(second.cpf, isNull);
      expect(second.contactEmail, isNull);
      expect(second.createdAt, FombokLocalDate.parse('2026-01-05'));
    });

    test('pageable and sort are pass through fields, never decoded', () {
      final payload = springPayload('order_page.json');
      expect(payload['pageable'], isA<Map<String, dynamic>>());
      expect(payload['sort'], isA<Map<String, dynamic>>());
      expect(payload['numberOfElements'], 2);
      expect(payload['first'], isTrue);
      expect(payload['last'], isFalse);
      expect(payload['empty'], isFalse);

      final page = FombokPage<String>.fromSpringMap(
        payload,
        (item) => (item as Map)['id'].toString(),
      );
      expect(page.data, <String>['o-1', 'o-2']);
      expect(page.total, 5);
      expect(page.totalPages, 3);
    });

    test('the content of the page cannot be mutated by the consumer', () {
      final page = FombokPage<Order>.fromSpringJson(
        springJson('order_page.json'),
        (item) => OrderMapper.fromMap(Map<String, dynamic>.from(item as Map)),
      );
      expect(() => page.data.add(page.data.first), throwsUnsupportedError);
    });
  });

  group('FombokPage against the real Spring empty page', () {
    test('an empty page still exposes the list and the total', () {
      final page = FombokPage<Map<String, dynamic>>.fromSpringJson(
        springJson('empty_page.json'),
        (item) => Map<String, dynamic>.from(item as Map),
      );
      expect(page.data, isEmpty);
      expect(page.total, 0);
      expect(page.totalPages, 0);
      expect(page.number, 0);
      expect(page.size, 25);
      expect(page.itemCount, 0);
      expect(page.isFirst, isTrue);
      expect(page.isLast, isTrue);
    });
  });

  group('FombokPage envelope rules', () {
    test('an empty payload is a single empty page, never an error (0051)', () {
      final page = FombokPage<String>.fromSpringMap(
        const <String, dynamic>{},
        (item) => item.toString(),
      );
      expect(page.data, isEmpty);
      expect(page.total, 0);
      expect(page.totalElements, 0);
      expect(page.totalPages, 0);
      expect(page.number, 0);
      expect(page.size, 0);
      expect(page.isFirst, isTrue);
      expect(page.isLast, isTrue);
    });

    test(
      'reads counts larger than a 32 bit integer and counts sent as text',
      () {
        final page = FombokPage<String>.fromSpringMap(const <String, dynamic>{
          'content': <String>['a'],
          'totalElements': 3000000000,
          'totalPages': '7',
          'number': '2',
          'size': '100',
        }, (item) => item.toString());
        expect(page.totalElements, 3000000000);
        expect(page.totalPages, 7);
        expect(page.number, 2);
        expect(page.size, 100);
      },
    );

    test('computes totalPages when the payload omits it', () {
      final page = FombokPage<int>.fromSpringMap(const <String, dynamic>{
        'content': <int>[1, 2],
        'totalElements': 5,
        'size': 2,
      }, (item) => item as int);
      expect(page.totalPages, 3);
    });

    test(
      'a page of size zero reports no pages instead of dividing by zero',
      () {
        final page = FombokPage<String>.fromSpringMap(const <String, dynamic>{
          'content': <String>[],
          'totalElements': 4,
          'size': 0,
        }, (item) => item.toString());
        expect(page.totalPages, 0);
        expect(page.isLast, isTrue);
      },
    );

    test('isLast follows the page index and the page count', () {
      FombokPage<String> pageAt(int number, int totalPages) =>
          FombokPage<String>.fromSpringMap(<String, dynamic>{
            'content': <String>['x'],
            'totalElements': 10,
            'size': 2,
            'number': number,
            'totalPages': totalPages,
          }, (item) => item.toString());
      expect(pageAt(0, 3).isLast, isFalse);
      expect(pageAt(2, 3).isLast, isTrue);
      expect(pageAt(3, 3).isLast, isTrue);
    });

    test('the item decoder is called once per item and its error surfaces', () {
      var calls = 0;
      FombokPage<String>.fromSpringMap(
        const <String, dynamic>{
          'content': <String>['a', 'b', 'c'],
          'totalElements': 3,
          'size': 3,
        },
        (item) {
          calls++;
          return item.toString();
        },
      );
      expect(calls, 3);

      expect(
        () => FombokPage<int>.fromSpringMap(const <String, dynamic>{
          'content': <String>['not a number'],
          'totalElements': 1,
          'size': 1,
        }, (item) => int.parse(item.toString())),
        throwsFormatException,
        reason: 'A failing decoder must not be swallowed by the envelope.',
      );
    });

    test('rejects a payload that is not a JSON object', () {
      expect(
        () => FombokPage<String>.fromSpringJson(
          '[1, 2]',
          (item) => item.toString(),
        ),
        throwsFormatException,
      );
      expect(
        () => FombokPage<String>.fromSpringJson(
          'null',
          (item) => item.toString(),
        ),
        throwsFormatException,
      );
    });
  });

  group('the customer response of the Spring back end', () {
    test('carries the Jackson shapes of the contracts', () {
      final payload = springPayload('customer_response.json');
      expect(payload['standing'], 'Active');
      expect(payload['creditLimit'], '1500.75');
      expect(payload['birthday'], '1815-12-10');
      expect(payload['lastAccessAt'], '2026-12-29T14:30:15');
      expect(payload['nickname'], isNull);
      expect(payload['address'], isA<Map<String, dynamic>>());

      expect(CustomerStanding.values, contains(CustomerStanding.active));
      expect(
        FombokMoney.parse(payload['creditLimit'] as String).minorUnits,
        BigInt.from(150075),
      );
      expect(
        FombokLocalDate.parse(payload['birthday'] as String).toIso8601String(),
        '1815-12-10',
      );
      expect(
        FombokLocalDateTime.parse(payload['lastAccessAt'] as String)
            .toIso8601String(),
        '2026-12-29T14:30:15',
      );
      expect(
        Map<String, dynamic>.from(payload['address'] as Map)['city'],
        'Votuporanga',
      );
    });

    test('an unknown standing from the back end falls back, never throws', () {
      final payload = springPayload('customer_response.json');
      final codec =
          ExampleOrderModelCustomerStandingFombokCodec.ensureInitialized();
      expect(codec.decodeWire(payload['standing']), CustomerStanding.active);
      expect(
        codec.decodeWire('UnderReview'),
        CustomerStanding.fombokUnknown,
        reason: 'A value the back end added later must never throw (0041).',
      );
    });
  });
}
