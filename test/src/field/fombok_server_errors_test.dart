import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/fombok.dart';

void main() {
  setUp(FombokServerErrors.clear);
  tearDown(FombokServerErrors.clear);

  group('FombokServerErrors', () {
    test('setFrom indexes the messages by Model.field', () {
      FombokServerErrors.setFrom('UserRequest', const {
        'email': 'must be unique',
        'cpf': 'must be a valid CPF',
      });

      expect(
        FombokServerErrors.messageFor('UserRequest', 'email'),
        'must be unique',
      );
      expect(
        FombokServerErrors.messageFor('UserRequest', 'cpf'),
        'must be a valid CPF',
      );
      expect(FombokServerErrors.messageFor('UserRequest', 'phone'), isNull);
      expect(FombokServerErrors.keys, ['UserRequest.cpf', 'UserRequest.email']);
    });

    test('setFrom replaces the previous messages of the model only', () {
      FombokServerErrors.setFrom('UserRequest', const {'email': 'first'});
      FombokServerErrors.setFrom('AddressRequest', const {'cep': 'CEP'});
      FombokServerErrors.setFrom('UserRequest', const {'cpf': 'second'});

      expect(FombokServerErrors.hasMessage('UserRequest', 'email'), isFalse);
      expect(FombokServerErrors.messageFor('UserRequest', 'cpf'), 'second');
      expect(FombokServerErrors.messageFor('AddressRequest', 'cep'), 'CEP');
    });

    test('setFrom ignores dotted field keys and empty messages', () {
      FombokServerErrors.setFrom('UserRequest', const {
        'UserRequest.email': 'cross model',
        'AddressRequest.cep': 'other model',
        'cpf': '   ',
      });

      expect(FombokServerErrors.keys, isEmpty);
    });

    test('a dotted field never collides with another model message', () {
      FombokServerErrors.setFrom('AddressRequest', const {
        'cep': 'CEP not found',
      });
      FombokServerErrors.setFrom('UserRequest', const {
        'AddressRequest.cep': 'must be unique',
      });

      expect(
        FombokServerErrors.messageFor('AddressRequest', 'cep'),
        'CEP not found',
        reason: 'A field of UserRequest must not overwrite AddressRequest.',
      );
      expect(FombokServerErrors.keys, ['AddressRequest.cep']);
    });

    test('setMessages joins multiple messages of one field', () {
      FombokServerErrors.setMessages('UserRequest', const {
        'name': ['must not be blank', 'must be at most 150 characters'],
      });

      expect(
        FombokServerErrors.messageFor('UserRequest', 'name'),
        'must not be blank\nmust be at most 150 characters',
      );
    });

    test('clearField removes only one field', () {
      FombokServerErrors.setFrom('UserRequest', const {
        'email': 'email error',
        'cpf': 'cpf error',
      });

      FombokServerErrors.clearField('UserRequest', 'email');

      expect(FombokServerErrors.hasMessage('UserRequest', 'email'), isFalse);
      expect(FombokServerErrors.messageFor('UserRequest', 'cpf'), 'cpf error');
    });

    test('clearModel removes only the messages of one model', () {
      FombokServerErrors.setFrom('UserRequest', const {'email': 'email error'});
      FombokServerErrors.setFrom('AddressRequest', const {'cep': 'cep error'});

      FombokServerErrors.clearModel('UserRequest');

      expect(FombokServerErrors.keys, ['AddressRequest.cep']);
    });

    test('listeners are notified on set and clear and can unsubscribe', () {
      var calls = 0;
      void listener() => calls++;
      FombokServerErrors.addListener(listener);

      FombokServerErrors.setFrom('UserRequest', const {'email': 'invalid'});
      expect(calls, 1);
      FombokServerErrors.clearField('UserRequest', 'email');
      expect(calls, 2);
      FombokServerErrors.clearField('UserRequest', 'email');
      expect(calls, 2, reason: 'No message was removed, no notification.');

      FombokServerErrors.removeListener(listener);
      FombokServerErrors.setFrom('UserRequest', const {'email': 'again'});
      expect(calls, 2);
    });

    test(
      'setField stores and clears one message and ignores dotted fields',
      () {
        FombokServerErrors.setField('UserRequest', 'phone', 'must be a phone');
        expect(
          FombokServerErrors.messageFor('UserRequest', 'phone'),
          'must be a phone',
        );

        FombokServerErrors.setField('UserRequest', 'phone', '   ');
        expect(FombokServerErrors.hasMessage('UserRequest', 'phone'), isFalse);

        FombokServerErrors.setField(
          'UserRequest',
          'AddressRequest.cep',
          'must be unique',
        );
        expect(FombokServerErrors.keys, isEmpty);
      },
    );
  });
}
