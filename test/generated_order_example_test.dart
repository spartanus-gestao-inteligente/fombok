import 'dart:convert';
import 'dart:io';

import 'package:fombok/example/order_model.dart';
import 'package:fombok/fombok.dart';
import 'package:fombok/fombok_generated/fombok_registry.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _springOrder() {
  final text = File('test/fixtures/spring/order_payment_status.json')
      .readAsStringSync();
  return Map<String, dynamic>.from(jsonDecode(text) as Map);
}

void main() {
  group('generated enum codec', () {
    test('single word enum writes UPPER_SNAKE', () {
      expect(CustomerStanding.active.fombokWireName, 'ACTIVE');
      expect(CustomerStanding.blocked.fombokWireName, 'BLOCKED');
    });

    test('multi word enum writes UPPER_SNAKE by default', () {
      expect(PaymentStatus.paid.fombokWireName, 'PAID');
      expect(PaymentStatus.failed.fombokWireName, 'FAILED');
    });

    test('the override map of fombok.yaml replaces the default wire value', () {
      expect(PaymentStatus.pendingPayment.fombokWireName, 'pending_payment');
    });

    test('reads UPPER_SNAKE, title case and lower snake alike', () {
      final codec =
          ExampleOrderModelPaymentStatusFombokCodec.ensureInitialized();
      expect(codec.decodeWire('PENDING_PAYMENT'), PaymentStatus.pendingPayment);
      expect(codec.decodeWire('pending_payment'), PaymentStatus.pendingPayment);
      expect(codec.decodeWire('pendingPayment'), PaymentStatus.pendingPayment);
      expect(codec.decodeWire('paid'), PaymentStatus.paid);
      expect(codec.decodeWire('Paid'), PaymentStatus.paid);
    });

    test('unknown value falls back to fombokUnknown and round trips raw', () {
      final codec =
          ExampleOrderModelPaymentStatusFombokCodec.ensureInitialized();
      expect(codec.decodeWire('REFUND_PENDING'), PaymentStatus.fombokUnknown);
      expect(codec.encodeWire(PaymentStatus.fombokUnknown), 'REFUND_PENDING');
    });

    test('empty payload falls back to fombokUnknown', () {
      final codec =
          ExampleOrderModelCustomerStandingFombokCodec.ensureInitialized();
      expect(codec.decodeWire(''), CustomerStanding.fombokUnknown);
      expect(codec.encodeWire(CustomerStanding.fombokUnknown), '');
    });
  });

  group('generated mapper with the Spring order fixture', () {
    test('decodes enum, money and date from the real payload', () {
      final order = OrderMapper.fromMap(_springOrder());
      expect(order.id, 'o-1');
      expect(order.status, PaymentStatus.pendingPayment);
      expect(order.standing, CustomerStanding.active);
      expect(order.cpf, '52998224725');
      expect(order.total, FombokMoney.parse('199.90'));
      expect(order.total!.minorUnits, BigInt.from(19990));
      expect(order.createdAt, FombokLocalDate.parse('2026-12-29'));
      expect(order.contactEmail, 'ada@example.com');
    });

    test('encodes money as a string and the date as ISO without shift', () {
      final order = OrderMapper.fromMap(_springOrder());
      final map = order.toMap();
      expect(map['status'], 'pending_payment');
      expect(map['standing'], 'ACTIVE');
      expect(map['total'], '199.90');
      expect(map['createdAt'], '2026-12-29');
      expect(map['total'], isA<String>());
    });

    test('an unknown status never throws and keeps the raw wire string', () {
      final payload = _springOrder()..['status'] = 'REFUND_PENDING';
      final order = OrderMapper.fromMap(payload);
      expect(order.status, PaymentStatus.fombokUnknown);
      expect(order.toMap()['status'], 'REFUND_PENDING');
    });

    test('an empty status maps to fombokUnknown', () {
      final payload = _springOrder()..['status'] = '';
      final order = OrderMapper.fromMap(payload);
      expect(order.status, PaymentStatus.fombokUnknown);
      expect(order.toMap()['status'], '');
    });

    test('a title case status parses to the member', () {
      final payload = _springOrder()..['status'] = 'PendingPayment';
      final order = OrderMapper.fromMap(payload);
      expect(order.status, PaymentStatus.pendingPayment);
    });

    test('a money amount with more decimals keeps every digit', () {
      final payload = _springOrder()..['total'] = '10.005';
      final order = OrderMapper.fromMap(payload);
      expect(order.total!.minorUnits, BigInt.from(10005));
      expect(order.total!.scale, 3);
      expect(order.toMap()['total'], '10.005');
    });
  });

  group('generated field descriptors', () {
    test('the map holds one descriptor per annotated field', () {
      expect(
        exampleOrderModelFombokFieldDescriptors.keys,
        containsAll([
          'Order.id',
          'Order.cpf',
          'Order.total',
          'Order.createdAt',
          'Order.contactEmail',
        ]),
      );
      expect(exampleOrderModelFombokFieldDescriptors.length, 5);
    });

    test('each descriptor carries its type, mask, parse and validate', () {
      final cpf = exampleOrderModelFombokFieldDescriptors['Order.cpf']!;
      expect(cpf.type, FombokFieldType.cpf);
      expect(cpf.optional, isTrue);
      expect(cpf.formatInput('52998224725'), '529.982.247-25');
      expect(cpf.parse('529.982.247-25'), '52998224725');
      expect(cpf.format('52998224725'), '529.982.247-25');
      expect(cpf.isValid('529.982.247-25'), isTrue);
      expect(cpf.isValid('529.982.247-26'), isFalse);

      final total = exampleOrderModelFombokFieldDescriptors['Order.total']!;
      expect(total.type, FombokFieldType.money);
      expect(total.currency, 'BRL');
      expect(total.scale, 2);
      expect(total.parse('1.234,56'), '1234.56');
      expect(total.format(FombokMoney.parse('199.90')), '199,90');

      final createdAt =
          exampleOrderModelFombokFieldDescriptors['Order.createdAt']!;
      expect(createdAt.type, FombokFieldType.date);
      expect(createdAt.datePattern, 'dd/MM/yyyy');
      expect(createdAt.parse('29/12/2026'), '2026-12-29');
      expect(
        createdAt.format(FombokLocalDate.parse('2026-12-29')),
        '29/12/2026',
      );
    });

    test('the constraints of the model reach the descriptor', () {
      final id = exampleOrderModelFombokFieldDescriptors['Order.id']!;
      expect(id.type, FombokFieldType.text);
      expect(id.validate(null), ['notNull']);
      expect(id.validate(''), ['notNull']);
      expect(id.validate('o-1'), isEmpty);
      expect(id.validate('x' * 41), ['size']);
    });

    test('the email constraint and the email type rule both run', () {
      final email =
          exampleOrderModelFombokFieldDescriptors['Order.contactEmail']!;
      expect(email.validate(null), isEmpty);
      expect(email.validate('ada@example.com'), isEmpty);
      final violations = email.validate('ada@');
      expect(violations, ['email.invalid']);
    });
  });
}
