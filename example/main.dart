import 'dart:convert';
import 'dart:io';

import 'package:fombok/fombok.dart';

/// Runnable example of Fombok (decision 0048).
///
/// It starts a mocked endpoint on loopback that answers a Spring-style JSON
/// payload, reads it with dart:io, and runs the locale value objects of the
/// six locales over the example data:
///
///     cd example
///     flutter pub get
///     dart run main.dart
Future<void> main(List<String> arguments) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) {
    if (request.uri.path == '/users/1') {
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode({
            'id': 1,
            'name': 'Ada Lovelace',
            'email': 'ada@example.com',
            'active': true,
            'document': '529.982.247-25',
            'country': 'BR',
          }),
        );
    } else {
      request.response.statusCode = HttpStatus.notFound;
    }
    unawaited(request.response.close());
  });

  final client = HttpClient();
  try {
    final request = await client.getUrl(
      Uri.parse('http://127.0.0.1:${server.port}/users/1'),
    );
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    final user = jsonDecode(body) as Map<String, dynamic>;

    print('Mocked endpoint answered ${response.statusCode}: $user');

    final cpf = Cpf.tryParse(user['document'] as String);
    if (cpf == null) {
      stderr.writeln('The mocked CPF is invalid.');
      exitCode = 1;
      return;
    }
    print('CPF valid: ${cpf.formatted}');

    final email = user['email'] as String;
    print('Email format valid: ${FombokEmailValidator.isValid(email)}');

    final phone = FombokPhoneNumber.tryParse(
      '11987654321',
      locale: FombokLocale.ptBr,
    );
    print(
      'Phone DDI ${phone!.ddi}, DDD ${phone.ddd}, '
      'national ${phone.national}, international ${phone.international}',
    );
    print(
      'Phone typed: ${FombokPhoneNumber.formatAsYouType('11987654321', locale: FombokLocale.ptBr)}',
    );

    final date = FombokDateOnly.tryParse('31/12/2026', FombokLocale.ptBr);
    print('Date stored without timezone: ${date.toString()}');

    final currency = FombokLocale.ptBr.currency;
    final amount = currency.parse(r'R$ 1.234,56');
    print('Money from text: ${currency.format(amount!)}');

    print(
      'Postal code CEP: ${FombokPostalCodeValue.format('01310100', FombokLocale.ptBr)}',
    );

    for (final locale in FombokLocale.values) {
      final rule = FombokDocuments.personFor(locale);
      print('${locale.tag} person document rule: ${rule.name}');
    }
  } finally {
    client.close(force: true);
    await server.close(force: true);
  }
}

void unawaited(Future<void> future) {
  future.catchError((Object _) {});
}
