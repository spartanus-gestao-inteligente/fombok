import 'package:flutter_test/flutter_test.dart';

import '../../support/project_paths.dart';

void main() {
  test('NOTICE records the vendored changes of M2', () {
    final notice = readProjectFile('NOTICE');
    expect(notice, contains('FombokApi'));
    expect(notice, contains('RestApi'));
    expect(notice, contains('HTTP QUERY'));
    expect(notice, contains('mappedModelTypes'));
    expect(notice, contains('_isFombokMappedType'));
    expect(notice, contains('_dartKeyLiteral'));
    expect(notice, contains('class_mapper_field_element.dart'));
    expect(notice, contains('record_mapper_field_element.dart'));
    expect(notice, contains('dlibphonenumber 1.1.79'));
  });

  test('pubignore excludes graphify-out', () {
    final pubignore = readProjectFile('.pubignore');
    expect(pubignore, contains('graphify-out/'));
  });

  test('README documents the server error cleanup and the document privacy '
      'note', () {
    final readme = readProjectFile('README.md');
    expect(readme, contains('FombokServerErrors.clear()'));
    expect(readme, contains('FombokServerErrors.clearModel(modelKey)'));
    expect(readme, contains('logout'));
    expect(readme, contains('Privacy note on personal and company documents'));
    for (final document in const [
      'CPF',
      'CNPJ',
      'SSN',
      'EIN',
      'DNI',
      'NIE',
      'SIREN',
      'SIRET',
      'Japanese corporate number',
      'Chinese unified social credit code',
      'LGPD',
      'GDPR',
      'do not log',
    ]) {
      expect(readme, contains(document), reason: document);
    }
  });
}
