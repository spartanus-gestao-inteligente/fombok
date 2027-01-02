import 'package:fombok/src/version/fombok_bundle.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the vendored library table names every project of the NOTICE', () {
    final names = fombokVendoredLibraries.map((item) => item.name).toList();
    expect(
      names,
      containsAll([
        'dart_mappable',
        'dart_mappable_builder',
        'retrofit',
        'retrofit_generator',
        'dio',
        'dio_web_adapter',
        'phone_numbers_parser',
        'Google libphonenumber metadata',
        'mix',
        'mix_annotations',
      ]),
    );
  });

  test(
    'every vendored library carries a version, a licence and a copyright',
    () {
      for (final item in fombokVendoredLibraries) {
        expect(item.version, isNotEmpty, reason: item.name);
        expect(item.license, isNotEmpty, reason: item.name);
        expect(item.copyright, isNotEmpty, reason: item.name);
        expect(item.url, startsWith('https://'), reason: item.name);
      }
    },
  );
}
