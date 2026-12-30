/// The upstream libraries vendored inside Fombok and their versions.
///
/// This table is the code side of the NOTICE file (decision 0046) and the
/// source of the `fombok upgrade` report (decision 0045).
library;

/// One vendored library.
class FombokVendoredLibrary {
  const FombokVendoredLibrary({
    required this.name,
    required this.version,
    required this.url,
    required this.license,
    required this.copyright,
  });

  final String name;
  final String version;
  final String url;
  final String license;
  final String copyright;
}

/// The vendored libraries of this build (decision 0040).
const List<FombokVendoredLibrary> fombokVendoredLibraries = [
  FombokVendoredLibrary(
    name: 'dart_mappable',
    version: '4.11.0',
    url: 'https://github.com/schultek/dart_mappable',
    license: 'MIT',
    copyright: 'Copyright (c) 2021 Kilian Schulte',
  ),
  FombokVendoredLibrary(
    name: 'dart_mappable_builder',
    version: '4.11.0',
    url: 'https://github.com/schultek/dart_mappable',
    license: 'MIT',
    copyright: 'Copyright (c) 2021 Kilian Schulte',
  ),
  FombokVendoredLibrary(
    name: 'retrofit',
    version: '4.10.0',
    url: 'https://github.com/trevorwang/retrofit.dart',
    license: 'MIT',
    copyright: 'Copyright (c) 2019 Trevor Wang',
  ),
  FombokVendoredLibrary(
    name: 'retrofit_generator',
    version: '10.2.6',
    url: 'https://github.com/trevorwang/retrofit.dart',
    license: 'MIT',
    copyright: 'Copyright (c) 2019 Trevor Wang',
  ),
  FombokVendoredLibrary(
    name: 'dio',
    version: '5.11.1',
    url: 'https://github.com/cfug/dio',
    license: 'MIT',
    copyright: 'Copyright (c) 2018 Wen Du (wendux), 2022 The CFUG Team',
  ),
  FombokVendoredLibrary(
    name: 'dio_web_adapter',
    version: '2.2.2',
    url: 'https://github.com/cfug/dio',
    license: 'MIT',
    copyright: 'Copyright (c) 2018 Wen Du (wendux), 2022 The CFUG Team',
  ),
];
