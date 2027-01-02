# Changelog

Fombok is designed and maintained by Leandro Batista Dias, Product Engineer at Spartanus Gestão Inteligente.

## 2.0.2

Documentation update with no functional or API changes: added the company
maintenance and support statement to the top of the README, the Why Fombok
benefits list, the production adoption section for Company and Vision, the
tested and approved back-ends statement (Spring Boot, Quarkus and Micronaut),
the supported platforms statement and the When to use, migration and rollback
section.

## 2.0.1

Documentation update with no functional or API changes: clarified the library
definition at the top of the README, updated the real migration section with
the final Company migration to Fombok 2.0.0 (generated API layer, company
pagination, LeadSheet with FombokTextField, generated constructors and
`@FieldDefault`, back-end message translations and honest line counts), and
listed the public usertest back-end and front reference repositories.

## 2.0.0

- Global back-end message translations (decision 0094):
  `generate.translations: true` in `fombok.yaml` makes `fombok start -g` and
  `fombok start` create the root `fombok_translations.yaml` template when it
  does not exist (never overwriting existing translations), and makes the
  builder generate `lib/fombok_generated/translations/fombok_translations.generated.dart`
  with the language-keyed map and `fombokRegisterTranslations()`, exported and
  registered by `fombok_registry.dart`. The watcher watches
  `fombok_translations.yaml`, and `translations: true` adds it to the
  `build.yaml` target sources. The new class annotation `@Translations()`
  marks the descriptors of a model class with `translatesServerMessages`, so
  `FombokTextField` translates the stored `FombokServerErrors` message using
  the active Flutter locale (`pt` resolves to `pt-BR`, `zh` to `zh-Hans`,
  `en` and `es` keep their tags), with fallback to the original English
  message and no new widget parameter. Missing translations, extra language
  blocks, multi-line messages, invalid YAML errors with file and line, and
  the default `false` (no extra file or generated code) are covered by tests.

- Constructor annotations in the Lombok style: `@WithoutConstructor()` generates
  a constructor with no parameters, `@CompulsoryConstructor()` generates named
  parameters only for the required fields, and `@FullConstructor()` generates
  one named parameter per public instance field, with `required this.name` for
  non-nullable fields without a default value and optional parameters for
  nullable fields or fields carrying `@FieldDefault(expr)`. Every annotation
  accepts `isConst: false`; `const` is used automatically when every instance
  field is final and not late. The constructor is synced into the model class
  as a normal member after the last declared field, with no marker comment, by
  `fombok start -g` and by each `fombok start` build before `build_runner`.
  Ownership is recorded in `.dart_tool/fombok/constructors.json` with source
  hash, annotation, field signature, span and constructor text. The sync is
  idempotent, updates the constructor when fields or annotations change, removes
  it when the annotation is removed, adopts an identical manual constructor
  silently, and stops with a readable conflict error for a differing manual
  constructor, a hand edited generated constructor, more than one constructor
  annotation on one class, or a constructor annotation without `@FombokModel()`.

Generation error messages were simplified to show only the error, the file and
how to resolve the problem, without internal decision numbers or references to
the old libraries. Documentation: updated the README migration section with the
real `fombok.yaml` and annotated enum examples of the production migration,
the correct file paths and enum classification, the real green build output,
and the real code examples for the small CRUD scenario; expanded Scenario 1
with the complete new project flow, the watcher outputs, the `lib/user.dart`
example and the real error message behavior. The README scenarios reflect the
real tests of Scenario 1 (new project from scratch) and Scenario 2 (small CRUD
test application) and document the real migration of Company (company_front)
with its final fombok.yaml, backend enum annotations, keep your own Dio
decision, before and after line counts, backend validation and known issues in
this same version. No functional API changes.

## 1.0.1

Metadata and quality update with no functional API changes: shortened the
pub.dev package description, updated the `built_collection`, `material_ui` and
`http_parser` dependency constraints, formatted the Dart sources with
`dart format` and fixed library doc comment placement. The README gained a
migration section covering new empty projects, small projects that still use
the legacy libraries and production migrations configured through
`fombok.yaml`. The public API and runtime behavior are unchanged.

## 1.0.0

### Corrections from the reference application review

- Documentation: the README documents every current feature with examples
  (annotations, model and enum mapping, `FombokTextField` parameters, graphic
  calendar configured on the widget per decision 0091, value objects,
  `@FombokApi` HTTP client, CLI, configuration, generated folders, privacy and
  credits), the Jackson/Spring Boot data contract, supported back-end stacks
  and audience, resource measurements for the development watcher/generator,
  code and effort estimate for an experienced human Flutter developer, and the verified platforms;
  `pubspec.yaml` description and topics were updated and pending P-019 was
  closed by decision 0092.

- Decision 0085, 0087, 0088, 0089, 0090 and 0091: graphic calendar on
  `FombokTextField`. The `@Date` annotation keeps only the date rule
  (`locale`, `pattern`, `localeField`, `message`, `messageBack`, `optional`);
  the calendar parameters move to the widget call: `graphicCalendar` (false by
  default), `calendarLocale` (`pt-BR`, `en`, `es`, `fr`, `ja`, `zh`,
  `zh-chinese`/`zh-lunar`), `calendarBackgroundColor`, `calendarArrowColor`,
  `calendarFontColor` (ARGB ints), `calendarFontFamily` (font family applied
  to every calendar text, sizes unchanged, platform fallback for missing
  glyphs), `databaseType` (`dart`, `postgres`, `mysql`, `mariadb`, `sqlserver`
  or `oracle`, validated by the widget with `ArgumentError`, and used for
  calendar limits and `date.range` validation), `calendarMarkStyle`
  (`FombokCalendarMarkStyle`: `ring` default, `double`, `bold`, `sharp`,
  matching arrow and selected day/month/year contour, no fill or state overlay
  on cells), `calendarIcon` (false by default, no internal icon; true draws the
  Fombok calendar icon) and `calendarIconColor` (ARGB icon stroke color,
  requires `calendarIcon: true` and never changes the field background).
  Invalid widget parameters throw a readable `ArgumentError` (or assertion
  for `calendarIconColor` without the icon); the generator and descriptor no
  longer carry calendar fields. The core exports `FombokDatabaseType`,
  `FombokDateRange`, `FombokCalendarMarkStyle` and `fombokDateRangeFor`. The
  calendar dialog focuses the month header on open, includes arrows and day
  cells in the Tab order, supports Enter/Space activation, closes with Escape
  once on Web and other platforms (including Web accessibility semantics),
  restores focus to the date field, keeps the screen below open, stops the
  Previous/Next arrows at the selectable bounds and removes the grey focus
  overlay from cells and header buttons, with no focus underline or extra
  focus indicator in the header; the Previous/Next arrow buttons also have
  transparent focus, hover, highlight and splash overlays. Each arrow is a single focusable
  button with accessible name from its tooltip. The generator validates every
  remaining annotation parameter and the wire contract stays ISO
  `yyyy-MM-dd`.

- Decision 0084: structured watcher messages immune to build_runner text
  changes. `fombok start` no longer parses the console output of
  `build_runner watch`. The wrapper polls the project signature (discovery
  manifest, `fombok.yaml` and sources under `lib/`) with a 400 ms interval and
  a 150 ms debounce, prints yellow `Generating...`, runs one
  `dart run build_runner build` per save, drains and discards the child
  output, and keeps watching after a failed build. Green comes from the exit
  code 0 plus the generated folder snapshot (`Generated N files:` or
  `No files changed.`); red comes from the structured builder diary
  `.dart_tool/fombok/build-diary.json` written by the builders on
  `SyntaxErrorInAssetException` and `FombokGenerationException` (file, line,
  column and message), with `Build failed.` when the diary is empty. The
  wrapper deletes the diary before each build, stops on SIGINT and keeps the
  FombokAnsi TTY and `NO_COLOR` rules.

- Decision 0083: the watcher wrapper no longer loads the analyzer. The
  Fombok builders, which already parse every source under `lib/` inside
  `build_runner`, write the eligible file paths, before the `exclude` list, to
  `.dart_tool/fombok/discovered.json`. `fombok start` reads that manifest,
  applies the current `fombok.yaml` exclusions and `classes` entries and checks
  each path with a plain file stat. When the manifest is absent or invalid, a
  light text scanner without the analyzer provides the startup report. The
  `fombok start -g` path and the streaming formatter of decision 0076 are
  unchanged.

- Decision 0082: r3 accessibility and polish fixes. `FombokTextField` draws
  its hint as an `ExcludeSemantics` widget, so the placeholder never becomes
  the accessible name of the input; the caller associates the visible label
  with `Semantics(label: ...)`. The phone mask normalizes a country calling
  code typed or pasted next to the mask prefix instead of duplicating it. The
  the reference application labels every input with its visible label through `LabeledField`,
  shows the saved ViaCEP notice only in `pt-BR`, uses readable document labels
  on the locale hint line and tests the new semantics and DDI normalization.

- Decision 0081: security review fixes from Richard. `@Pattern` now rejects
  ambiguous repetition as well as nested quantifiers (`^(a|aa)+$`,
  `^(?:a|aa)*$`, `^(a|ab)+$`, `(a?)+`, `(?:a?){2,}`, `{m,}`), in generation
  and in the runtime pattern cache. NOTICE records the `RestApi` to
  `FombokApi` rename, HTTP QUERY and mapped model routing in
  retrofit_generator, and `_dartKeyLiteral` in dart_mappable_builder. CLI
  writes resolve real paths and refuse symbolic links or targets outside the
  project root; Flutter SDK roots from `FLUTTER_ROOT`/`FLUTTER_HOME` are
  accepted only when they match the executing SDK; generated descriptor
  strings escape carriage returns and control characters; `graphify-out/` is
  excluded from the package; `FombokServerErrors` documents session and screen
  cleanup; the README privacy note covers every supported document type.

- Decision 0078: `@Phone` gains `ddi` (bool, default false), `ddd` (bool, default
  true) and `type` (`FombokPhoneType?`, `mobile` or `landline`, default null
  accepts both). The new `FombokPhoneType` enum maps to the vendored
  `PhoneNumberType.mobile` and `PhoneNumberType.fixedLine`. Placeholder, mask,
  parse and validation follow the three options, the country calling code
  length and the metadata example numbers; with `ddd: false` the subscriber
  mask and validation use the country area prefix. `FombokFieldDescriptor`
  carries `phoneDdi`, `phoneDdd` and `phoneType`, and the generator validates
  and emits them with the matching placeholder. The parameterless behavior is
  unchanged. dlibphonenumber 1.1.79 (Apache 2.0) is credited in NOTICE as an
  algorithm reference only.
- Decision 0079: placeholder refinements. CNPJ shows `AA.AAA.AAA/AAAA-00`
  (numeric and 2026 alphanumeric validation unchanged), email is
  `fombok@email.com` in every locale, the date placeholder shows the pattern
  letters of the locale (`dd/MM/yyyy`, `MM/dd/yyyy`, `yyyy/MM/dd`,
  `yyyy-MM-dd`), and the `en` postal code placeholder is `00000` (ZIP+4 and UK
  postcode remain accepted). The document placeholders keep their real
  formats; the surveyed Dart CPF/CNPJ libraries are recorded as conformance
  references in NOTICE, not vendored.
- Decision 0080: the default validation messages in English are recorded as
  the standard table of `FombokFieldDescriptor.defaultMessageFor`
  (`Required field`, `Invalid length`, `Invalid format`, `Invalid email
  address`, `Invalid CPF`, `Invalid CNPJ`, `Invalid phone number`, `Invalid
  postal code`, `Invalid amount`, `Invalid date`, the document messages and
  `Invalid value`). The `phone.mobile` and `phone.landline` codes fall under
  the `phone` prefix. The messageBack channel of decision 0068 is unchanged.

- Decision 0077: FombokTextField keeps its state across list recycling and
  clears local errors on edit. The widget mixes in `AutomaticKeepAliveClientMixin`
  so the internal controller, text and validation state survive when a lazy
  list such as `ListView` scrolls the item out of view. A local error already
  shown from a previous submit, blur or typing validation is revalidated as
  the user edits the field and disappears when the value becomes valid. The
  the reference application forms moved to a non recycled `SingleChildScrollView` with a
  `Column`, the date field keeps its initial value updated, icon only buttons
  and extended FABs expose their accessible labels, and widget tests cover
  scrolling to Salvar with every value preserved, local error clearing and the
  accessibility labels.

- Decision 0076: watcher output formatting. `fombok start` reads the child
  `build_runner watch` process as a stream and prints a short yellow
  `Generating...` line on each save, a green summary listing the generated
  files when the rebuild succeeds, and one red `Error in path:line: message`
  summary when the saved file is broken. The watcher stays alive after an
  error. The first compilation and `fombok start -g` keep their current
  output; ANSI colours are used only on a TTY with ANSI support and respect
  `NO_COLOR`. Unit tests cover the parser, the formatter, the snapshot of the
  generated files and the CLI streaming path.

- Decision 0075: the HTTP client annotation is named `FombokApi` (`@FombokApi()`)
  and replaces `RestApi` with no alias. The vendored generator, the client code
  generator, the analyzer discovery and the source reference cleaner recognize
  and migrate the new name; examples, tests, goldens, README and ARCHITECTURE
  use `@FombokApi`. Public API documentation refers to the Fombok HTTP client
  instead of Retrofit; the NOTICE and Credits sections keep the legal credit to
  retrofit and retrofit_generator.

- Decision 0072: dynamic locale and currency field references and readable
  message fallback. `@Phone`, `@PostalCode` and `@Date` accept `localeField`;
  `@Money` accepts `currencyField`; the generator validates the referenced
  field and refuses an empty name, a missing field or `@Date` combining
  `pattern` with `localeField`. `FombokModelValues` stores the runtime values
  by `Model.field`, and `FombokFieldDescriptor` resolves the locale, date
  pattern, currency and scale at runtime (`resolvedLocaleTag`,
  `resolvedDatePattern`, `resolvedCurrency`, `resolvedScale`), including the
  dynamic placeholder and dynamic `formatInput`, `parse`, `format` and
  `validate`. `FombokTextField` listens to model value changes and schedules
  the rebuild after the frame when the tree is locked. A `messageBack` field
  without a local message now shows the readable English default from
  `FombokFieldDescriptor.defaultMessageFor`, never the raw violation code.
- Decision 0073: money mask significant digits and caret. `FombokMoneyRule.formatInput`
  and `FombokCurrencyInfo.mask` strip leading padding zeros before formatting,
  and the input formatter keeps the caret by the digits to its right for money,
  so typing `150050` digit by digit produces `1.500,50` with the caret at the
  end instead of wrapping into the padding zero.

First complete release of Fombok. The library is complete and maintained:
contributions are welcome for corrections and maintenance, not for new
features (decision 0064).

### Configuration and generation

- Decision 0071: complete English dartdoc on every public symbol exported by
  `package:fombok/fombok.dart` and `package:fombok/ui.dart`, including the
  annotations and their parameters, `FombokTextField` and all its parameters
  with a usage example, validation enums, descriptor and registry, server
  error channel, page, date, money, locale value objects and validators,
  enum codecs, versions, exceptions and the public CLI surface. `dart doc`
  runs with exit code 0 and no documentation edits changed behavior.

- Decision 0070: `FombokTextField` shows the default placeholder (hint) of
  the field type and locale automatically, taken from the generated field
  descriptor (`placeholder` and `resolvedPlaceholder`). An optional
  `placeholder` parameter overrides the hint. Defaults cover CPF, CNPJ, phone
  by locale, postal code by locale, date by pattern and locale, money by
  currency and scale, email, SSN, EIN, DNI, NIE, SIREN, SIRET, Japanese
  corporate number and Chinese unified social credit code; plain text has no
  default. The placeholder goes to `InputDecoration.hintText`.
- `FombokTextField` has no label feature at all: the label parameter is
  removed, the descriptor has no label field, the widget sets no decoration
  label, and the label is entirely a normal Flutter widget chosen by the
  caller (for example a `Text` above the field). The default placeholder
  above stays as the hint. The reference application wraps the fields with its own
  `LabeledField` Flutter widget and the example uses a `Text` above the
  field.

- Decision 0069 (security hardening from the deep scan): the field override
  value is escaped (`\`, `'`, `$`, line breaks) in the generated mapper and
  the parser refuses quotes and control characters in override keys and
  values; generated source comments sanitize control characters and generated
  imports, exports and list entries use safe Dart string literals; the model
  currency escape handles `$` and line breaks; `generate.folder` is restricted
  to `[A-Za-z0-9_./-]` and XML escaped in `.idea` files; `@Pattern` limits the
  text to 256 characters and rejects nested quantifiers (ReDoS) and is
  documented as synchronous on the UI; `FombokServerErrors` always prefixes
  `modelKey` and ignores field names with a dot; the CLI asks for
  confirmation when Fombok is absent, uses the Dart executable of the running
  Flutter SDK and no longer passes `--delete-conflicting-outputs`; the CI
  pins checkout and flutter-action by commit SHA, declares
  `permissions: contents: read` and runs OSV-Scanner against `pubspec.lock`.

- Decision 0068: back-end validation messages via Fombok. `message`, `messageBack: true`
  and the new `@MessageBack` field annotation cover local messages, server messages
  per annotation and every server message of a field, including unknown rules.
  `message` and `messageBack: true` on the same annotation stop the generator with
  a readable error; `messageBack` defaults to false. `FombokServerErrors` is the
  server error channel indexed by `Model.field` (`setFrom`, `setMessages`,
  `clearField`, `clearModel`); `FombokTextField` shows the server message below
  the field when the model annotation opts in and clears it when the user edits
  the field. `typeError: server` disables local validation and shows the server
  message.

- Decision 0067: generated code is organized by category under
  `lib/fombok_generated/` (`models/`, `enums/`, `validations/` and `api/`)
  with the root `fombok_registry.dart` reexporting everything and exposing
  `fombokRegisterFieldDescriptors()`. File names stay derived from the source
  path, so there is no collision. This revises decision 0039.
- Decision 0067: `FombokTextField` takes `modelKey` and `field` (no descriptor
  and no locale in the public API), resolves the generated descriptor from
  the runtime registry and throws a readable error naming the model and field
  when it is missing. `validateKey` selects when the error fires (`submit` by
  default, `blur`, `typing`) and `typeError` selects the error category
  (`required`, `invalid` by default, `server`); the message comes from the
  field annotation of the model.

- Automatic model discovery (decision 0060): every eligible model under `lib/`
  is generated without a line in `fombok.yaml`, which now only lists what to
  exclude, optional per file overrides and the generator switches. Files that
  declare a public enum, including enum-only files, are discovered and get
  their enum codec automatically; `exclude` still wins.
- `exclude` accepts files and folders, and `classes` is optional; the old `yes`
  key is accepted for compatibility and ignored.
- `fombok start -g` also removes `dart_mappable_builder` and
  `retrofit_generator` from `dev_dependencies` and keeps `build_runner`. On
  the confirmed replacement it also deletes the generated artifacts left by
  the replaced libraries under `lib/` (`*.mapper.dart`, `*.freezed.dart` and
  the `*.g.dart` of retrofit and json_serializable), without touching
  `lib/fombok_generated` or the `.g.dart` of other generators, and cleans the
  `part` and `part of` directives that pointed to them, reporting how many
  files it removed and what it cleaned.
- Source reference cleanup on the confirmed replacement (decision 0061): removes
  the `dart_mappable` imports, annotations and `with XMappable` mixins, swaps
  the `retrofit` import for `package:fombok/fombok.dart` and drops the
  `parser: Parser.DartMappable` argument of `@RestApi`, which is renamed to `@FombokApi`; files that still
  import `package:dio` are reported as manual migration needed.
- Generated clients route a mapped model request body through the generated
  `toMap()` extension, so `@Body` works with `@FombokApi()` on a model that
  carries no `toJson()` method of its own, and the upstream generator warning
  about the missing `toJson()` is suppressed for Fombok mapped models.
- The UI entrypoint (`FombokTextField`) consumes `material_ui`, the Material
  library of Flutter 3.50, so the field shares the Material widgets of a
  consumer app built with `material_ui`.
- `@QUERY` (RFC 10008) is generated through Dio `query`, with `@Body`, `@Query`
  and `@Header`, the same response and error contract and a local HttpServer
  test that proves the server receives HTTP `QUERY` with the body.
- `@Date(locale: ...)` derives the screen mask from the locale (pt-BR
  `dd/MM/yyyy`, en `MM/dd/yyyy`, es and fr `dd/MM/yyyy`, ja `yyyy/MM/dd`, zh
  `yyyy-MM-dd`) when `pattern` is omitted; the wire remains ISO-8601.

- `@FombokEnum()` (decision 0065) marks an enum as managed by Fombok and makes
  the `fombokUnknown` member optional. With the member the closed codec of
  decision 0041 is generated unchanged; without it the open codec decodes an
  unknown value to null, keeps the raw string for the `fombokUnknown(String? raw)`
  arm of the generated nullable `when`, and raises a readable
  `FombokUnknownEnumValueException` in a non nullable field.
- `@FombokModel()` (decision 0066) marks a model class. Inside it the field
  annotations use short names: `@NotNull`, `@Size`, `@Pattern`, `@Email`,
  `@Phone`, `@Cpf`, `@Cnpj`, `@Date`, `@PostalCode`, `@Money`, `@Ssn`, `@Ein`,
  `@Dni`, `@Nie`, `@Siren`, `@Siret`, `@JpCorporateNumber` and
  `@CnUnifiedSocialCreditCode`. An annotated class without `@FombokModel()` is a
  readable generation error. `@Email` is the single email annotation and
  validates the address; the separate email constraint was removed.
- The value objects that collided with the short annotation names were renamed
  with the Fombok prefix: `FombokCpf`, `FombokCnpj`, `FombokMoney`, `FombokSsn`,
  `FombokEin`, `FombokDni`, `FombokNie`, `FombokSiren`, `FombokSiret`,
  `FombokJpCorporateNumber` and `FombokCnUnifiedSocialCreditCode`. The old
  long annotation names and the old value object names were removed, with no
  aliases.


### Data layer

- One meta-package for the Flutter data layer: annotations, mapper, Fombok HTTP
  client and Dio vendored together and driven by `fombok.yaml`.
- Generated code lives in a central folder (`lib/fombok_generated/`) as
  standalone libraries exported by one registry.
- Jackson contract for Spring Boot, Quarkus and Micronaut: UPPER_SNAKE enum
  wire values with a tolerant read, the closed `fombokUnknown` fallback or the
  open `@FombokEnum()` null shape, `FombokMoney` with scaled integer units,
  component-only dates with
  explicit offset preservation, and the Spring Data `Page` envelope.
- Generated enum codecs carry `when`, including the `fombokUnknown` arm, in the closed and the open shapes.
- Generated clients construct the vendored Dio internally by default, so a
  consumer never imports a vendor path; HTTP annotations are exported from
  `package:fombok/fombok.dart`.
- `generate.mix` turns the Mix chaining library on or off and
  `generate.client` turns the API client generator on or off.
- `generated_files_visible` writes or removes the editor hiding entries in
  `.vscode/settings.json` and `.idea/`.
- Field descriptors generated from model annotations, with locale-aware phone
  and postal code, money currency and scale, date pattern and the documents of
  the six locales.

### Value objects

- Six locales: `pt-BR`, `en`, `es`, `fr`, `ja` and `zh`, covering national
  documents, postal codes, phone numbers with AsYouType formatting, e-mail,
  currency formatting and date-only values.

### UI layer (opt in)

- Mix vendored inside the package and reachable only through
  `package:fombok/ui.dart`.
- Input widget `FombokTextField` consuming the generated field descriptor.

### CLI and tooling

- `fombok start -g`, `fombok start` and `fombok upgrade`, documented as
  `dart run` commands (`dart run fombok start -g`, `dart run fombok start`,
  `dart run build_runner build`) because `flutter pub run` prints a
  deprecation notice.
- `fombok build.yaml` merge, `build_runner` dev dependency and editor hiding
  entries managed idempotently.
- Licence notices for every vendored library, architecture and contributing
  guides, runnable Flutter example.

### Security and compatibility

- Effective floor Flutter 3.50.4 and Dart 3.14.4, enforced at runtime with the
  readable version floor error. The pubspec environment accepts the ten stable
  releases behind the floor (down to Flutter 3.47.4 and Dart 3.13.3), so pub
  resolves on an older stable and the CLI and builder report the floor.
- Web, Android and Linux builds verified; iOS, Windows and macOS unverified.
