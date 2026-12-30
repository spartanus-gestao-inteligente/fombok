import 'package:fombok/src/enum/fombok_enum_mapper.dart';
import 'package:fombok/src/vendor/dart_mappable/dart_mappable.dart';
import 'package:flutter_test/flutter_test.dart';

enum Sample { first, secondValue, fombokUnknown }

class SampleCodec extends FombokEnumMapper<Sample> {
  SampleCodec()
    : super(
        members: const {'FIRST': Sample.first, 'SECOND_VALUE': Sample.secondValue},
        unknown: Sample.fombokUnknown,
      );
}

void main() {
  group('fombokNormaliseWireName', () {
    test('single word lower case becomes upper case', () {
      expect(fombokNormaliseWireName('active'), 'ACTIVE');
    });

    test('camel case splits into upper snake', () {
      expect(fombokNormaliseWireName('pendingPayment'), 'PENDING_PAYMENT');
    });

    test('lower snake and title case reach the same key', () {
      expect(fombokNormaliseWireName('pending_payment'), 'PENDING_PAYMENT');
      expect(fombokNormaliseWireName('Active'), 'ACTIVE');
      expect(fombokNormaliseWireName('PENDING_PAYMENT'), 'PENDING_PAYMENT');
    });
  });

  group('FombokEnumMapper', () {
    test('writes a single word in upper snake', () {
      expect(SampleCodec().encodeWire(Sample.first), 'FIRST');
    });

    test('writes a multi word member in upper snake', () {
      expect(SampleCodec().encodeWire(Sample.secondValue), 'SECOND_VALUE');
    });

    test('reads lower case payload', () {
      final codec = SampleCodec();
      expect(codec.decodeWire('active-like'), Sample.fombokUnknown);
      expect(codec.decodeWire('first'), Sample.first);
      expect(codec.decodeWire('SECOND_value'), Sample.secondValue);
    });

    test('reads Jackson title case payload', () {
      expect(SampleCodec().decodeWire('SecondValue'), Sample.secondValue);
    });

    test('unknown value falls back to fombokUnknown and keeps the raw string', () {
      final codec = SampleCodec();
      expect(codec.decodeWire('NEW_BACKEND_VALUE'), Sample.fombokUnknown);
      expect(codec.unknownRaw, 'NEW_BACKEND_VALUE');
      expect(codec.encodeWire(Sample.fombokUnknown), 'NEW_BACKEND_VALUE');
    });

    test('empty payload falls back to fombokUnknown and serialises back', () {
      final codec = SampleCodec();
      expect(codec.decodeWire(''), Sample.fombokUnknown);
      expect(codec.unknownRaw, '');
      expect(codec.encodeWire(Sample.fombokUnknown), '');
    });

    test('null payload falls back to fombokUnknown and stays null', () {
      final codec = SampleCodec();
      expect(codec.decodeWire(null), Sample.fombokUnknown);
      expect(codec.hasPreservedRaw, isTrue);
      expect(codec.encodeWire(Sample.fombokUnknown), isNull);
    });

    test('registers in the mapper container for a model field', () {
      final container = MapperContainer.globals;
      container.use(SampleCodec());
      expect(container.fromValue<Sample>('second_value'), Sample.secondValue);
      expect(container.toValue<Sample>(Sample.secondValue), 'SECOND_VALUE');
      expect(container.unuse<Sample>(), isNotNull);
    });
  });
}
