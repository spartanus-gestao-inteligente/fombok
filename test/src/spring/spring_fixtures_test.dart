/// The real Spring Boot payloads under `test/fixtures/spring/` (decision 0042).
///
/// Decision 0042 asks for "a sample back-end contract kept under
/// `test/fixtures/spring/` with real Spring Boot JSON for each contract, so the
/// behaviour is tested against real payloads, not against hand-built JSON".
/// This file is the guard of that folder: every payload has to exist, to be
/// valid JSON and to keep the shape Jackson actually writes for the contract it
/// stands for, so a fixture cannot rot into a hand-built map without anyone
/// noticing.
///
/// The Jackson shapes pinned here, with the Fombok contract each one feeds:
///
/// - a `BigDecimal` travels as a JSON string in plain decimal notation (0042),
///   never as a JSON number and never in exponent form;
/// - a `LocalDateTime` travels as ISO-8601 with no offset and no `Z` (0042);
/// - a `LocalDate` travels as `yyyy-MM-dd` (0042);
/// - an `OffsetDateTime` travels as ISO-8601 carrying its offset (0042);
/// - an enum travels as text (0008, 0041);
/// - a Spring Data `Page` is an envelope with `content`, `totalElements`,
///   `totalPages`, `number` and `size` plus the pass-through `pageable` and
///   `sort` (0042).
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/example/order_model.dart';
import 'package:fombok/fombok.dart';
import 'package:fombok/fombok_generated/fombok_registry.dart';

import '../../support/project_paths.dart';

/// Every payload of the fixtures folder, with the contract it stands for.
const Map<String, String> springFixtures = <String, String>{
  'order_payment_status.json': 'enum, money and LocalDate of one order',
  'order_page.json': 'a Spring Data Page of orders',
  'empty_page.json': 'an empty Spring Data Page',
  'page_users.json': 'a Spring Data Page of users',
  'money_account.json': 'the BigDecimal money contract',
  'date_event.json': 'the date and time contracts',
  'customer_response.json': 'a full back end response',
};

Map<String, dynamic> _payload(String name) => Map<String, dynamic>.from(
  jsonDecode(readProjectFile('$springFixtureFolder/$name')) as Map,
);

void main() {
  group('the Spring fixtures of decision 0042', () {
    test('every payload exists, is valid JSON and is a JSON object', () {
      final folder = Directory(projectPath(springFixtureFolder));
      expect(
        folder.existsSync(),
        isTrue,
        reason: 'The folder $springFixtureFolder is missing.',
      );
      for (final name in springFixtures.keys) {
        final file = File('${folder.path}${Platform.pathSeparator}$name');
        expect(
          file.existsSync(),
          isTrue,
          reason:
              'The fixture "$name" is missing: it stands for '
              '${springFixtures[name]}.',
        );
        expect(
          () => _payload(name),
          returnsNormally,
          reason: 'The fixture "$name" is not a JSON object.',
        );
      }
    });

    test('no fixture is left without a consumer in the suite', () {
      // A fixture nothing reads is a fixture that can rot unnoticed. Every file
      // in the folder has to be named by at least one test file.
      final folder = Directory(projectPath(springFixtureFolder));
      final names = folder
          .listSync()
          .whereType<File>()
          .map((file) => file.uri.pathSegments.last)
          .where((name) => name.endsWith('.json'))
          .toList();
      expect(
        names.toSet(),
        springFixtures.keys.toSet(),
        reason:
            'A fixture was added to or removed from '
            '$springFixtureFolder without being listed in this guard.',
      );

      final testSources = Directory(projectPath('test'))
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .map((file) => file.readAsStringSync())
          .join('\n');
      for (final name in names) {
        expect(
          testSources.contains(name),
          isTrue,
          reason: 'No test reads the fixture "$name".',
        );
      }
    });

    test('every money value is a plain decimal string, never a number', () {
      final decimal = RegExp(r'^-?\d+(\.\d+)?$');
      for (final entry in <String, List<String>>{
        'money_account.json': <String>[
          'balance',
          'overdraftLimit',
          'fee',
          'largeAmount',
        ],
        'order_payment_status.json': <String>['total'],
        'customer_response.json': <String>['creditLimit'],
      }.entries) {
        final payload = _payload(entry.key);
        for (final key in entry.value) {
          expect(
            payload[key],
            isA<String>(),
            reason:
                'Jackson sends the BigDecimal "$key" of ${entry.key} as a '
                'plain decimal string (decision 0042).',
          );
          expect(
            decimal.hasMatch(payload[key] as String),
            isTrue,
            reason:
                'The amount "$key" of ${entry.key} must be plain decimal '
                'notation, with no exponent.',
          );
        }
      }
    });

    test('every naive date time carries no offset and no Z', () {
      final naive = RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?$');
      final payload = _payload('date_event.json');
      expect(naive.hasMatch(payload['createdAt'] as String), isTrue);
      expect(
        naive.hasMatch(payload['createdAtWithFraction'] as String),
        isTrue,
      );
      expect(payload['createdAt'], isNot(contains('Z')));
      expect(payload['createdAt'], isNot(contains('+')));

      final customer = _payload('customer_response.json');
      expect(naive.hasMatch(customer['lastAccessAt'] as String), isTrue);
    });

    test('the offset date time payload keeps its offset', () {
      final payload = _payload('date_event.json');
      expect(payload['scheduledAt'], '2026-12-29T14:30:15-03:00');
      expect(payload['utcAt'], '2026-12-29T17:30:15Z');
      expect(payload['dueDate'], '2026-12-31');
      expect(
        payload['dueDate'],
        isNot(contains('T')),
        reason: 'A LocalDate stays date only (decision 0042).',
      );
    });

    test('every page payload carries the Spring Data envelope', () {
      for (final name in <String>[
        'order_page.json',
        'empty_page.json',
        'page_users.json',
      ]) {
        final payload = _payload(name);
        expect(
          payload['content'],
          isA<List<dynamic>>(),
          reason: 'The page "$name" must carry content.',
        );
        expect(payload['totalElements'], isA<int>());
        expect(payload['totalPages'], isA<int>());
        expect(payload['number'], isA<int>());
        expect(payload['size'], isA<int>());
        expect(
          payload['pageable'],
          isA<Map<String, dynamic>>(),
          reason:
              'Spring Data writes pageable, which Fombok ignores as a '
              'pass-through field (decision 0042).',
        );
        expect(payload['sort'], isA<Map<String, dynamic>>());
      }
    });

    test('the enum payloads are text, never an index', () {
      expect(_payload('order_payment_status.json')['status'], isA<String>());
      expect(_payload('order_payment_status.json')['standing'], isA<String>());
      expect(_payload('customer_response.json')['standing'], isA<String>());
      final orders = _payload('order_page.json')['content'] as List;
      for (final item in orders) {
        expect((item as Map)['status'], isA<String>());
        expect(item['standing'], isA<String>());
      }
    });

    test(
      'the order page payload carries the drift a real back end produces',
      () {
        final orders = _payload('order_page.json')['content'] as List;
        expect(orders, hasLength(2));
        expect((orders.first as Map)['status'], 'PENDING_PAYMENT');
        expect(
          (orders.first)['standing'],
          'Active',
          reason: 'The Jackson title case of an enum.',
        );
        expect(
          (orders.last as Map)['status'],
          'RefundRequested',
          reason: 'A value the back end added after the client was generated.',
        );
        expect(
          (orders.last as Map<String, dynamic>)['standing'],
          'blocked',
          reason: 'The lower case wire value of an enum.',
        );
        expect(
          (orders.last)['cpf'],
          isNull,
          reason: 'Jackson writes null for an absent field.',
        );
      },
    );
  });

  group('the Quarkus payload differs in enum formatting and parses', () {
    test('reads the camel case enum of a Quarkus payload', () {
      final payload = Map<String, dynamic>.from(
        jsonDecode(
          readProjectFile(
            '$springFixtureFolder/../quarkus/order_payment_status.json',
          ),
        ) as Map,
      );
      final order = OrderMapper.fromMap(payload);
      expect(order.id, 'o-1');
      expect(
        order.status,
        PaymentStatus.pendingPayment,
        reason:
            'Decision 0022: the Quarkus payload writes pendingPayment while '
            'Spring writes PENDING_PAYMENT; the tolerant read must parse both.',
      );
      expect(order.standing, CustomerStanding.active);
      expect(order.total, FombokMoney.parse('199.90'));
    });

    test('reads the lower case enum of a Quarkus customer payload', () {
      final payload = Map<String, dynamic>.from(
        jsonDecode(
          readProjectFile(
            '$springFixtureFolder/../quarkus/customer_response.json',
          ),
        ) as Map,
      );
      final codec =
          ExampleOrderModelCustomerStandingFombokCodec.ensureInitialized();
      expect(codec.decodeWire(payload['standing']), CustomerStanding.active);
      expect(
        Map<String, dynamic>.from(payload['address'] as Map)['city'],
        'Votuporanga',
      );
    });
  });
}
