# Fombok

One package for the Flutter data layer, in the spirit of **Lombok** for Java and
targeting the **Jackson** contract that Spring Boot, Quarkus and Micronaut
developers already use: annotations, mapper, Retrofit client and Dio in one
place, vendored together and driven by one configuration file, `fombok.yaml`.

Fombok is a library, not a framework. It offers three independent, removable
capabilities: the data layer, Mix with generated chaining (opt in), and value
objects by locale. Nothing here controls the application lifecycle, the file
structure or the state management.

## Requirements

The version floor is the current Flutter stable release and later only.
This build requires **Flutter 3.47.9** and **Dart 3.13.7** or newer. An older
SDK stops with one readable line that names the required version and the
version found. The floor is raised deliberately when a new Flutter stable
becomes the reference.

## Quick start in three steps

1. Add the package to the project:

   ```sh
   flutter pub add fombok
   ```

2. Run the installer once. It warns about `dart_mappable`, `retrofit` and
   `dio`, asks for confirmation, removes them and replaces them with Fombok,
   adds `build_runner`, writes `fombok.yaml` and `build.yaml` and runs the
   first generation pass:

   ```sh
   dart run fombok start -g
   ```

3. Enable a class in `fombok.yaml` and save. Every switch starts off, so
   nothing is generated until the file authorises it:

   ```yaml
   classes:
     - path: lib/features/user_model.dart
       yes: true
   ```

Then run `dart run fombok start` to watch the project and regenerate on save.
Control C ends the watcher; there is no stop command. The generated code lives
in `lib/fombok_generated/` and the application imports only
`lib/fombok_generated/fombok_registry.dart`.

## The configuration file

`fombok.yaml` is the single source of truth for generation. An annotation
never authorises generation; the configuration file does. The schema is
documented in the file that `fombok start -g` writes:

```yaml
version: 1
classes:
  - path: lib/features/user_model.dart
    yes: true
    caseStyle: upperSnake
    override: {}
    serializers: [money, date, page]
exclude:
  - lib/legacy_thing.dart
generate:
  folder: lib/fombok_generated
  mix: false
generated_files_visible: false
```

`exclude` wins over `classes`, and the CLI reports the conflict instead of
generating silently. A stale `path` is a generation error naming the exact
file.

## Jackson contract

Fombok targets Jackson based back ends and names the three stacks covered by
default. The rules are the same for all of them because all three serialise
with Jackson by default:

| Contract | Jackson rule (Spring Boot, Quarkus, Micronaut) | Fombok behaviour |
| --- | --- | --- |
| Enum | Constant name on the wire, for example `PENDING_PAYMENT` | Writes UPPER_SNAKE, reads case-insensitively, and maps an unknown value to `fombokUnknown` preserving the raw string instead of throwing |
| Field casing | camelCase Java fields, snake_case usually configured per project | `caseStyle` per class: `upperSnake` (default), `lowerSnake`, `camel`, `asIs`; `override` map for `@JsonProperty` |
| Money | `BigDecimal` as a plain decimal string, for example `"1234.56"` | Converted to `Money` with scaled integer units (`BigInt`) plus the currency code; no `double` anywhere in the path |
| Date | `LocalDateTime` without timezone, `LocalDate` date only, `OffsetDateTime` with offset | Read as component-only `FombokLocalDateTime` or `FombokLocalDate`, never shifted by the device timezone; an offset preserves its offset in ISO-8601 |
| Pagination | Spring Data `Page`: `content`, `totalElements`, `totalPages`, `number`, `size` | Generated `Page<T>` (alias `FombokPage<T>`) with a `data` getter returning `List<T>` and `total`; `pageable` and `sort` are ignored pass-through fields |

## Value objects and validators by locale

The set is closed at six locales: `pt-BR`, `en`, `es`, `fr`, `ja` and `zh`.
Each locale brings document validators, postal code, phone, default currency
and a date-only type, with validation, formatting and a typing mask. Every
validator cites its official source, and the source also travels in the code
as a `source` constant.

| Locale | National documents | Postal code | Currency | Date pattern |
| --- | --- | --- | --- | --- |
| `pt-BR` | CPF; CNPJ including the alphanumeric format of 2026 | CEP `NNNNN-NNN` | BRL | `dd/MM/yyyy` |
| `en` (US) | SSN; EIN | US ZIP / ZIP+4 and UK postcode | USD | `MM/dd/yyyy` |
| `es` | DNI; NIE | `NNNNN`, province 01 to 52 | EUR | `dd/MM/yyyy` |
| `fr` | SIREN; SIRET | `NNNNN`, department 01 to 95 and overseas 97x/98x | EUR | `dd/MM/yyyy` |
| `ja` | Corporate number (13 digits) | `NNN-NNNN` | JPY | `yyyy/MM/dd` |
| `zh` | Unified social credit code (18 characters) | `NNNNNN` | CNY | `yyyy-MM-dd` |

Official sources, per validator:

- CPF and CNPJ: Receita Federal do Brasil, CPF modulo 11 check digits and
  Instrucao Normativa RFB 2.229/2024 with the CNPJ alfanumerico perguntas e
  respostas for the alphanumeric format (letters A to Z in the first 12
  positions, value ASCII minus 48, same modulo 11 weights).
- SSN: Social Security Administration, SSN randomization and invalid SSN
  exclusions (area not `000`, not `666` and not `900` to `999`, group not
  `00`, serial not `0000`, plus the documented samples and the reserved
  `987-65-432x` range).
- EIN: Internal Revenue Service, valid EIN prefixes (IRM 21.7.13 and
  Publication 1635), the 83 valid two digit prefixes.
- DNI and NIE: Ministerio del Interior (Spain), Orden INT/2058/2007, control
  letter modulo 23 over `TRWAGMYFPDXBNJZSQVHLCKE`.
- SIREN and SIRET: INSEE (France), Luhn check digit, 9 and 14 digits.
- Japanese corporate number: National Tax Agency Corporate Number Publication
  Site, check digit `9 - (weighted sum mod 9)` with weights 1 and 2 from the
  rightmost base digit.
- Chinese unified social credit code: GB 32100-2015, 31 character alphabet
  and modulo 31 check character with the published weights.
- Postal codes: Correios, USPS Publication 28, Royal Mail and BS 7666,
  Correos, La Poste, Japan Post, China Post.
- Phone: Google libphonenumber metadata, pruned to the six regions.

### Phone

The phone value object is `FombokPhoneNumber`. It parses the raw input,
validates against the metadata, exposes the national and international
formats, exposes the country calling code (DDI) and the area code (DDD in
Brazil) as separate fields, and formats while the user types with the
AsYouType behaviour:

```dart
final phone = FombokPhoneNumber.tryParse(
  '(11) 98765-4321',
  locale: FombokLocale.ptBr,
);
phone!.ddi;          // 55
phone.ddd;           // 11
phone.national;      // (11) 98765-4321
phone.international; // +55 11 98765-4321
phone.e164;          // +5511987654321

FombokPhoneNumber.formatAsYouType('1198765', locale: FombokLocale.ptBr);
// (11) 98765
```

The phone library is a Dart port of libphonenumber vendored under
`lib/src/vendor/phone_numbers_parser` with its metadata pruned to Brazil,
United States, Spain, France, Japan and China. The disabled regions are
removed, not downloaded.

The `en` locale is the United States (decision 0030), so the metadata holds
only US numbers: a Canadian number of the North American Numbering Plan
(`+1 416 555 0123`, `4165550123`) or a United Kingdom number (`020 7946 0958`)
is rejected in `en`, even though the `en` postal code rule also accepts the
United Kingdom. That is the closed scope of the six locales, not a missing
rule; a project that needs another region handles it outside the package.


### Email

Email is one global validator for every locale, format only:
`FombokEmailValidator.isValid`. It checks a single at sign, an allowed local
part, a domain with at least one dot, no consecutive dots and the standard
length limits. It does not check existence, does not query MX records and does
not call a verification service. Anything beyond format is out of scope
permanently.

### Privacy note on the SSN

A United States Social Security Number has **no check digit**. The `Ssn`
validator confirms structure only, following the SSA exclusions; it cannot
confirm that the number was issued. Collecting an SSN carries privacy
obligations: collect it only when a legal or business requirement demands it,
protect it as sensitive personal data, do not log it and follow the privacy
law that applies to your users (for example LGPD or GDPR).

## Mix and the generated chaining

Mix is the single styling system of the package (decision 0027) and it is opt
in: import `package:fombok/ui.dart` and turn `generate.mix` on in `fombok.yaml`.
With the switch on, the build writes `fombok_chaining.dart` into the generated
folder; with the switch off, no Flutter code is generated at all.

```dart
import 'package:fombok/ui.dart';

Widget card = Text('Order ready')
    .padding(16)
    .center()
    .backgroundColor(const Color(0xFFF7F2E8))
    .borderRadius(12);
```

`center()` fills the parent when the constraints are tight and shrinks to its
child when they are loose, so `padding(16).center().backgroundColor(...)` paints
a card sized to its content, never the whole screen, and it stays safe inside a
`Row`.

`width()` and `height()` are extension methods on `Widget`, and Flutter declares
getters with the same names on `SizedBox`. The instance getter wins, so
`SizedBox(width: 50, height: 20).width(120)` does not compile. Keep the receiver
typed as `Widget` or call the helper after another one:

```dart
final Widget box = const SizedBox(width: 50, height: 20);
box.width(120); // Box
const SizedBox(width: 50, height: 20).margin(0).width(120); // also Box
```

## Generated files and editor hiding

Generated code lives in `lib/fombok_generated/`, a normal folder inside
`lib/`, so the analyzer, the compiler and `package:` imports reach it with no
extra configuration. Every generated file carries a header stating that it is
generated, the command that regenerates it and the warning that manual edits
are lost on the next run. The application imports only
`lib/fombok_generated/fombok_registry.dart`.

The folder is hidden at the editor level only, by `files.exclude` in
`.vscode/settings.json` and the excluded folder entry in `.idea/`. The switch
`generated_files_visible` controls only those editor entries, never
generation. Hiding is cosmetic and per machine: it does not stop
`dart format`, `dart analyze`, search or Go to File from reaching the files.
A project without VS Code or Android Studio simply sees a normal folder and
loses nothing. Deleting the folder by accident is recovered by running
`dart run build_runner build` again.

## Removal: the three replaced packages cannot coexist

`dart_mappable`, `retrofit` and `dio` cannot stay in a project that uses
Fombok: Fombok ships its own copies of all three, and keeping the originals
means two runtimes, two generations over the same files and two Dio types. On
`fombok start -g`, the CLI warns in English, lists the project files that
import the packages about to be removed, and asks for confirmation. Confirmed,
it removes each one that exists and adds `fombok`; refused, it aborts and
leaves the project byte for byte untouched. A third party package that depends
on `dio` cannot be satisfied by removal alone; that corner is documented and
measured separately.

## Verbosity comparison

The comparison is reproducible. It counts the committed example files under
`example/verbosity/` with a small script:

```sh
dart run tool/verbosity.dart
```

The script counts physical, code (non blank, non comment) and blank lines of
one model and one API client written twice, once in pure Flutter/Dart and
once with Fombok:

```
Verbosity comparison (decision 0048)

example/verbosity/manual/user.dart   total 120  code 102  comment 4  blank 14
example/verbosity/fombok/user.dart   total  45  code  31  comment 5  blank  9

Code lines: 71 fewer with Fombok (70% reduction).
```

Re-run the script after any change to verify the numbers instead of trusting
this copy.

## Example project

`example/` is runnable. It starts a mocked endpoint on loopback, reads a
Spring style JSON payload and exercises the locale value objects:

```sh
cd example
flutter pub get
dart run main.dart
```

## Roadmap: an invitation to the community

The first release carries the data layer, Mix with generated chaining, the
value objects by locale, the licence compliance, the documentation and the
tests. The components that are ready are the ones listed in this README.

The items below were considered and deliberately left out of the first
release. They are a suggestion, not a promise: whoever wants one can
contribute it.

- Enum to UI
- Typed assets
- Typed error
- Typed routes
- Forms with Bean Validation field errors
- Component presets

## Credits

Fombok is built on top of dart_mappable, dart_mappable_builder, retrofit,
retrofit_generator, dio and dio_web_adapter (MIT), Mix (MIT, opt in through
`package:fombok/ui.dart`), and phone_numbers_parser (MIT) with Google
libphonenumber metadata (Apache License 2.0), pruned to six regions. The
vendored copies keep their original licence files, and the changes made to
each one are declared in the [NOTICE](NOTICE) file, with the Apache 2.0
change declaration for the libphonenumber metadata.

Fombok is MIT licensed. See [LICENSE](LICENSE).

## Handover and abandonment policy

If the project receives no maintenance response for ninety consecutive days,
it is considered abandoned. The publication rights pass to the second verified
publisher member, and absent a second member the repository is archived
read-only. The handover kit (contributing guide, architecture
summary and entry level issues labelled `good first issue`) accompanies the
publication so a new maintainer can build, test and publish from the
repository documents alone.

## Running the tests

The generated code under `lib/fombok_generated` is not committed (decision
0039), so a fresh clone generates it before running the suite:

    flutter pub get
    dart run build_runner build
    flutter analyze
    flutter test

The CI workflow in `.github/workflows/ci.yaml` runs the same steps. `flutter
test` is the test command because the UI suites under `test/ui` need the Flutter
test binding; the pure Dart suites also run with `dart test`.
