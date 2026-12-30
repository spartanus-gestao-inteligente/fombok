/// Behaviour of the enum codec runtime (decisions 0008 and 0041).
///
/// The codec is the headline feature of the data layer, so the tolerant read
/// and the lossless unknown fallback are pinned here as behaviour, separate
/// from the shape of the generated text, which the golden set pins.
///
/// Decision 0041 requires: UPPER_SNAKE wire value, case insensitive read
/// tolerant of the Jackson title case and of the lower snake case, the
/// `fombokUnknown` member preserving the raw string, and the per class
/// `override` map of fombok.yaml. Single word, multi word, unknown value, lower
/// case payload, empty payload and one class using the override map are the
/// cases that decision names.
library;

import 'package:fombok/example/order_model.dart';
import 'package:fombok/fombok_generated/fombok_registry.dart';
import 'package:fombok/src/enum/fombok_enum_mapper.dart';
import 'package:fombok/src/vendor/dart_mappable/dart_mappable.dart'
    show MapperContainer;
import 'package:flutter_test/flutter_test.dart';

enum _Standing { active, blocked, awaitingDocumentReview, fombokUnknown }

/// A codec with the default UPPER_SNAKE wire values.
class _StandingCodec extends FombokEnumMapper<_Standing> {
  _StandingCodec()
    : super(
        members: const <String, _Standing>{
          'ACTIVE': _Standing.active,
          'BLOCKED': _Standing.blocked,
          'AWAITING_DOCUMENT_REVIEW': _Standing.awaitingDocumentReview,
        },
        unknown: _Standing.fombokUnknown,
      );
}

/// A codec that replaces one wire value, as the override map of fombok.yaml
/// does for the Jackson `@JsonProperty` case of decision 0041.
class _OverriddenStandingCodec extends FombokEnumMapper<_Standing> {
  _OverriddenStandingCodec()
    : super(
        members: const <String, _Standing>{
          'ACTIVE': _Standing.active,
          'bloqueado': _Standing.blocked,
          'AWAITING_DOCUMENT_REVIEW': _Standing.awaitingDocumentReview,
        },
        unknown: _Standing.fombokUnknown,
      );
}

void main() {
  group('enum codec wire value', () {
    test('writes a single word and a multi word member as UPPER_SNAKE', () {
      final codec = _StandingCodec();
      expect(codec.encodeWire(_Standing.active), 'ACTIVE');
      expect(
        codec.encodeWire(_Standing.awaitingDocumentReview),
        'AWAITING_DOCUMENT_REVIEW',
      );
    });

    test('an overridden wire value replaces the default transform', () {
      final codec = _OverriddenStandingCodec();
      expect(codec.encodeWire(_Standing.blocked), 'bloqueado');
      expect(codec.encodeWire(_Standing.active), 'ACTIVE');
    });

    test('the generated codec writes the override of fombok.yaml', () {
      // lib/example/order_model.dart is generated with the override
      // pendingPayment -> pending_payment in the fombok.yaml of this package.
      expect(PaymentStatus.pendingPayment.fombokWireName, 'pending_payment');
      expect(CustomerStanding.blocked.fombokWireName, 'BLOCKED');
    });
  });

  group('enum codec tolerant read', () {
    test('reads the same member whatever the case of the payload', () {
      final codec = _StandingCodec();
      for (final payload in <String>[
        'ACTIVE',
        'active',
        'Active',
        '  ACTIVE  ',
      ]) {
        expect(
          codec.decodeWire(payload),
          _Standing.active,
          reason: 'The payload "$payload" must read as active.',
        );
      }
    });

    test('reads upper snake, lower snake, title case and camel case alike', () {
      final codec = _StandingCodec();
      for (final payload in <String>[
        'AWAITING_DOCUMENT_REVIEW',
        'awaiting_document_review',
        'Awaiting_Document_Review',
        'AwaitingDocumentReview',
        'awaitingDocumentReview',
      ]) {
        expect(
          codec.decodeWire(payload),
          _Standing.awaitingDocumentReview,
          reason: 'The payload "$payload" must read as awaitingDocumentReview.',
        );
      }
    });

    test('reads a payload whose case is mixed in an unusual way', () {
      // Decision 0041 requires a genuinely case insensitive read, so a mixed
      // case payload such as aCtIvE has to reach the same member as ACTIVE.
      final codec = _StandingCodec();
      expect(codec.decodeWire('aCtIvE'), _Standing.active);
      expect(codec.decodeWire('AcTiVe'), _Standing.active);
      final payment =
          ExampleOrderModelPaymentStatusFombokCodec.ensureInitialized();
      expect(payment.decodeWire('pAiD'), PaymentStatus.paid);
    });

    test('an override replaces the default transform of that member', () {
      // Decision 0041: the override map replaces the default transform, so the
      // UPPER_SNAKE value the member would have had on its own is no longer
      // read once the member is overridden.
      final codec = _OverriddenStandingCodec();
      expect(codec.decodeWire('bloqueado'), _Standing.blocked);
      expect(
        codec.decodeWire('BLOCKED'),
        _Standing.fombokUnknown,
        reason: 'The override replaces the default wire value.',
      );
      expect(
        codec.decodeWire('ACTIVE'),
        _Standing.active,
        reason: 'Members without an override keep the default transform.',
      );
    });

    test('reads an overridden wire value without case sensitivity', () {
      final codec = _OverriddenStandingCodec();
      expect(codec.decodeWire('bloqueado'), _Standing.blocked);
      expect(codec.decodeWire('BLOQUEADO'), _Standing.blocked);
      expect(codec.decodeWire('Bloqueado'), _Standing.blocked);
    });

    test(
      'the generated codec reads the override of fombok.yaml tolerantly',
      () {
        final codec =
            ExampleOrderModelPaymentStatusFombokCodec.ensureInitialized();
        expect(
          codec.decodeWire('pending_payment'),
          PaymentStatus.pendingPayment,
        );
        expect(
          codec.decodeWire('PENDING_PAYMENT'),
          PaymentStatus.pendingPayment,
        );
        expect(
          codec.decodeWire('Pending_Payment'),
          PaymentStatus.pendingPayment,
        );
        expect(
          codec.decodeWire('pendingPayment'),
          PaymentStatus.pendingPayment,
        );
        expect(codec.decodeWire('PAID'), PaymentStatus.paid);
      },
    );
  });

  group('enum codec unknown fallback', () {
    test('an unknown value never throws and keeps the raw string', () {
      final codec = _StandingCodec();
      expect(codec.decodeWire('CHARGEBACK_OPEN'), _Standing.fombokUnknown);
      expect(codec.unknownRaw, 'CHARGEBACK_OPEN');
      expect(codec.hasPreservedRaw, isTrue);
      expect(codec.encodeWire(_Standing.fombokUnknown), 'CHARGEBACK_OPEN');
    });

    test('the most recent unknown value wins', () {
      // Documented contract of the runtime: the unknown member is one value per
      // enum, so the last raw string received is the one preserved.
      final codec = _StandingCodec();
      codec.decodeWire('FIRST_UNKNOWN');
      codec.decodeWire('SECOND_UNKNOWN');
      expect(codec.unknownRaw, 'SECOND_UNKNOWN');
      expect(codec.encodeWire(_Standing.fombokUnknown), 'SECOND_UNKNOWN');
    });

    test('an empty payload falls back and serialises back as empty', () {
      final codec = _StandingCodec();
      expect(codec.decodeWire(''), _Standing.fombokUnknown);
      expect(codec.encodeWire(_Standing.fombokUnknown), '');
    });

    test('a null payload falls back and stays null', () {
      final codec = _StandingCodec();
      expect(codec.decodeWire(null), _Standing.fombokUnknown);
      expect(codec.hasPreservedRaw, isTrue);
      expect(codec.encodeWire(_Standing.fombokUnknown), isNull);
    });

    test('a payload that is not text is read through its string form', () {
      final codec = _StandingCodec();
      expect(codec.decodeWire(42), _Standing.fombokUnknown);
      expect(codec.unknownRaw, '42');
      expect(codec.encodeWire(_Standing.fombokUnknown), '42');
    });

    test('resetUnknownRaw clears the preserved string', () {
      final codec = _StandingCodec();
      codec.decodeWire('CHARGEBACK_OPEN');
      codec.resetUnknownRaw();
      expect(codec.hasPreservedRaw, isFalse);
      expect(codec.unknownRaw, isNull);
      expect(codec.encodeWire(_Standing.fombokUnknown), isNull);
    });

    test('a known value after an unknown keeps the preserved raw string', () {
      final codec = _StandingCodec();
      codec.decodeWire('CHARGEBACK_OPEN');
      expect(codec.hasPreservedRaw, isTrue);
      expect(codec.decodeWire('ACTIVE'), _Standing.active);
      expect(codec.hasPreservedRaw, isTrue);
      expect(codec.unknownRaw, 'CHARGEBACK_OPEN');
      expect(codec.encodeWire(_Standing.fombokUnknown), 'CHARGEBACK_OPEN');
    });

    test('a list with one unknown then a known value keeps the raw string', () {
      final codec = _StandingCodec();
      final decoded = <_Standing>[
        codec.decodeWire('CHARGEBACK_OPEN'),
        codec.decodeWire('ACTIVE'),
      ];
      expect(decoded, [_Standing.fombokUnknown, _Standing.active]);
      expect(codec.encodeWire(decoded.first), 'CHARGEBACK_OPEN');
    });

    test('a codec told not to remember keeps no raw string', () {
      final codec = _ForgetfulStandingCodec();
      expect(codec.decodeWire('CHARGEBACK_OPEN'), _Standing.fombokUnknown);
      expect(codec.hasPreservedRaw, isFalse);
      expect(codec.unknownRaw, isNull);
      expect(codec.encodeWire(_Standing.fombokUnknown), isNull);
    });
  });

  group('enum codec through the mapper container', () {
    test('a model field reads and writes the enum through the codec', () {
      final codec = _StandingCodec();
      final container = mapperContainerFor(codec);
      addTearDown(() => container.unuse<_Standing>());
      expect(
        container.fromValue<_Standing>('awaiting_document_review'),
        _Standing.awaitingDocumentReview,
      );
      expect(
        container.toValue<_Standing>(_Standing.awaitingDocumentReview),
        'AWAITING_DOCUMENT_REVIEW',
      );
    });

    test('an unknown payload crosses the container without throwing', () {
      final codec = _StandingCodec();
      final container = mapperContainerFor(codec);
      addTearDown(() => container.unuse<_Standing>());
      expect(
        container.fromValue<_Standing>('BRAND_NEW_VALUE'),
        _Standing.fombokUnknown,
      );
      expect(
        container.toValue<_Standing>(_Standing.fombokUnknown),
        'BRAND_NEW_VALUE',
      );
    });
  });

  group('open enum codec from @FombokEnum (0065)', () {
    test('known values decode and unknown values decode to null', () {
      final codec =
          ExampleOrderModelDeliveryMethodFombokCodec.ensureInitialized();
      expect(codec.decodeWire('PICKUP'), DeliveryMethod.pickup);
      expect(codec.decodeWire('express'), DeliveryMethod.express);
      expect(codec.decodeWire('Standard'), DeliveryMethod.standard);
      expect(codec.decodeWire('DRONE'), isNull);
      expect(codec.unknownRaw, 'DRONE');
      expect(codec.encodeWire(DeliveryMethod.pickup), 'PICKUP');
      expect(
        ExampleOrderModelDeliveryMethodFombokCodec.fromWire('express'),
        DeliveryMethod.express,
      );
      expect(
        ExampleOrderModelDeliveryMethodFombokCodec.fromWire('DRONE'),
        isNull,
      );
      expect(
        ExampleOrderModelDeliveryMethodFombokCodec.toWire(
          DeliveryMethod.express,
        ),
        'EXPRESS',
      );
      expect(ExampleOrderModelDeliveryMethodFombokCodec.toWire(null), isNull);
    });

    test('the generated when arm receives null and the preserved raw', () {
      String label(DeliveryMethod? value) => value.when(
        pickup: () => 'Retirada',
        express: () => 'Expresso',
        standard: () => 'Padrão',
        fombokUnknown: (raw) => 'Desconhecido:$raw',
      );
      final codec =
          ExampleOrderModelDeliveryMethodFombokCodec.ensureInitialized();
      final unknown = codec.decodeWire('DRONE');
      expect(label(unknown), 'Desconhecido:DRONE');
      expect(label(DeliveryMethod.pickup), 'Retirada');
      expect(label(DeliveryMethod.standard), 'Padrão');
    });

    test('the enum wire name getter works on nullable values', () {
      expect(DeliveryMethod.pickup.fombokWireName, 'PICKUP');
      DeliveryMethod? none;
      expect(none.fombokWireName, isNull);
    });

    test('the mapper container returns null for a nullable enum field', () {
      final codec =
          ExampleOrderModelDeliveryMethodFombokCodec.ensureInitialized();
      final container = MapperContainer.globals;
      container.use(codec);
      addTearDown(() => container.unuse<DeliveryMethod>());
      expect(container.fromValue<DeliveryMethod?>('DRONE'), isNull);
      expect(
        container.fromValue<DeliveryMethod?>('express'),
        DeliveryMethod.express,
      );
      expect(
        () => container.fromValue<DeliveryMethod>('DRONE'),
        throwsA(
          predicate(
            (error) =>
                error.toString().contains('unknown wire value') &&
                error.toString().contains('DeliveryMethod'),
          ),
        ),
      );
    });
  });
}

/// A codec that is told not to preserve the raw string of an unknown value.
class _ForgetfulStandingCodec extends FombokEnumMapper<_Standing> {
  _ForgetfulStandingCodec()
    : super(
        members: const <String, _Standing>{'ACTIVE': _Standing.active},
        unknown: _Standing.fombokUnknown,
        rememberUnknownRaw: false,
      );
}

MapperContainer mapperContainerFor(FombokEnumMapper<_Standing> codec) {
  final container = MapperContainer.globals;
  container.use(codec);
  return container;
}
