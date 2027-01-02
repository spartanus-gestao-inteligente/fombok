# Fombok

One package for the Flutter data layer, in the spirit of **Lombok** for Java and
targeting the **Jackson** contract that Spring Boot, Quarkus and Micronaut
developers already use: annotations, mapper, Fombok HTTP client and Dio in one
place, vendored together and driven by one configuration file, `fombok.yaml`.

Fombok is a library, not a framework. It offers three independent, removable
capabilities: the data layer, Mix with generated chaining (opt in), and value
objects by locale. Nothing here controls the application lifecycle, the file
structure or the state management.

Today Fombok is a Dart and Flutter data-layer library for Jackson contract
back ends (Spring Boot, Quarkus and Micronaut), covering annotations, model
and enum mapping, validation and masks, the graphic calendar field, the HTTP
client, constructor generation and translation of back-end messages, with a
CLI and a watcher.

Fombok is designed, maintained and supported by the **Spartanus Gestão
Inteligente** engineering team, approved by the company, and open to external
contributors. It is maintained continuously, with regular updates, fixes and
new releases. Support: **fombok@spartanus.com.br**.

## Why Fombok

- One dependency replaces `dart_mappable`, `retrofit` and `dio` in the Flutter data layer.
- Annotations drive model mapping, enums, validation, masks, constructors, generated HTTP
  clients and back-end message translation, with no hand-written boilerplate.
- `FombokTextField` resolves masks, validators, calendar and localized messages from generated
  descriptors.
- The CLI and watcher keep mappers, API clients, constructors and translations in sync on save.
- Jackson contract shared with Spring Boot, Quarkus and Micronaut.
- Complete documentation with real application examples, high test coverage and company-backed
  support and maintenance.

## What Fombok covers today

- Annotations on models: `@FombokModel`, `@FombokEnum`, the type and mask
  bindings (`@Cpf`, `@Cnpj`, `@Phone`, `@Email`, `@Date`, `@Money`,
  `@PostalCode`, `@Ssn`, `@Ein`, `@Dni`, `@Nie`, `@Siren`, `@Siret`,
  `@JpCorporateNumber`, `@CnUnifiedSocialCreditCode`), the constraints
  (`@NotNull`, `@Size`, `@Pattern`), `message` and `messageBack`, and the
  `@MessageBack` marker.
- Generated code: model mappers (`fromMap`, `fromJson`, `toMap`, `toJson`,
  `copyWith`), enum codecs (UPPER_SNAKE wire, tolerant read, `fombokUnknown`
  closed or `@FombokEnum` open, `when`), field descriptors, HTTP clients from
  `@FombokApi`, Mix chaining when `generate.mix` is true, and one root
  registry.
- Runtime UI: `FombokTextField` with masks, locale-aware validation, hints,
  server messages, dynamic locale and currency fields, and the internal
  graphic calendar (all calendar options are parameters of the widget:
  `graphicCalendar`, `calendarLocale`, colors, `calendarFontFamily`,
  `databaseType`, `calendarMarkStyle`, `calendarIcon` and
  `calendarIconColor`).
- Values and rules for the six locales (`pt-BR`, `en`, `es`, `fr`, `ja`,
  `zh`): documents, postal codes, phones with AsYouType, email format,
  currencies and date patterns.
- Contracts with the Jackson stacks (Spring Boot, Quarkus, Micronaut):
  enums, field casing, `FombokMoney` with `BigInt`, timezone-free dates,
  Spring `Page`, HTTP `QUERY` (RFC 10008) and back-end validation messages.
- CLI (`fombok start -g`, `fombok start`, `fombok upgrade`), `fombok.yaml`
  discovery and overrides, generated folders, editor hiding, version floor
  and licence notices.

## Requirements

The effective version floor is the current Flutter stable release and later
only. This build requires **Flutter 3.50.4** and **Dart 3.14.4** or newer. An
older SDK stops with one readable line that names the required version and the
version found. The floor is raised deliberately when a new Flutter stable
becomes the reference.

The package resolves on the ten stable releases before that floor, down to
**Flutter 3.47.4** and **Dart 3.13.3**: `flutter pub get` succeeds there, and
`fombok start -g`, `fombok start` and the generator then refuse with the same
floor message instead of pub failing during version solving. On Flutter 3.50.4
and later everything runs.

## Quick start in three steps

1. Add the package to the project:

   ```sh
   flutter pub add fombok
   ```

2. Run the installer once. It warns about `dart_mappable`, `retrofit`, `dio`
   and their builders `dart_mappable_builder` and `retrofit_generator`, asks
   for confirmation, removes them, replaces them with Fombok, adds
   `build_runner`, writes `fombok.yaml` and `build.yaml` and runs the first
   generation pass:

   ```sh
   dart run fombok start -g
   ```

3. Nothing needs to be listed: Fombok discovers every eligible model under
   `lib/` and generates it automatically (decision 0060). `fombok.yaml` only
   lists what must be excluded and the optional per file adjustments:

   ```yaml
   exclude:
     - lib/legacy_thing.dart
     - lib/widgets

   classes:
     - path: lib/features/user_model.dart
       caseStyle: camel
   ```

Then run `dart run fombok start` to watch the project and regenerate on save.
Control C ends the watcher; there is no stop command. The generated code lives
in `lib/fombok_generated/` and the application imports only
`lib/fombok_generated/fombok_registry.dart`.

## The configuration file

`fombok.yaml` remains the single source of truth for generation, never an
annotation. Since decision 0060 the default is automatic discovery: Fombok
generates every eligible model under `lib/`, outside the generated folder and
generated files (`*.g.dart`, `*.freezed.dart`, `*.generated.dart`,
`*.mocks.dart`), and the file only lists what to exclude and the optional per
file adjustments. The schema is documented in the file that `fombok start -g`
writes:

```yaml
version: 1
exclude:
  - lib/legacy_thing.dart
  - lib/widgets
classes:
  - path: lib/features/user_model.dart
    caseStyle: camel
    override:
      email: emailAddress
    serializers: [money, date, page]
generate:
  folder: lib/fombok_generated
  mix: false
  client: true
  translations: false
generated_files_visible: false
```

An eligible model is a public, concrete class with a public generative
constructor and public fields that is not a Widget, State, ChangeNotifier,
mixin or extension (abstract, sealed and interface classes are skipped). A
file that declares a public enum is eligible too, including a file that holds
only enums such as `lib/models/user_status.dart`; its codec (UPPER_SNAKE wire
value, tolerant read and `fombokUnknown` fallback) is generated automatically
without a `classes` entry. A file with a class and an enum together generates
both the mapper and the enum codecs, and a private enum is skipped. A
file with a public class marked `@FombokApi` is an API client and is generated
too even though the interface is abstract. The HTTP client annotation is
`@FombokApi()` (decision 0075). `exclude` accepts a `.dart` file or
a folder path, and a folder excludes every file below it; `exclude` wins over
`classes` and the automatic discovery, and the CLI reports the conflict
instead of generating silently. A `classes` entry is optional and acts as per
file override (`caseStyle`, `override`, `serializers`). A stale `path` in
`classes` is a generation error naming the exact file. `caseStyle` applies to
class fields and defaults to `camel`, the Jackson default; enum wire values
stay UPPER_SNAKE unless the `override` map replaces one. `override` maps an
enum member or a class field to its wire value. Override keys and values are
plain text: quotes (`"` or `'`) and control characters are refused by the
parser, and the generator escapes `\`, `'`, `$` and line breaks when emitting
the generated key (decision 0069). `serializers` accepts the
known Spring contracts `money`, `date` and `page`; any other name is a
configuration error. `generate.mix` switches the chaining generator,
`generate.client` switches the API client generator and
`generate.translations` switches the global back-end message translation map
described in Translated back-end messages. The old `yes` key is still
accepted for compatibility and ignored.

## Migration scenarios

There are three adoption scenarios, each with its own starting point and
sequence of commands. The old libraries (`dart_mappable`, `retrofit` and `dio`
with their builders) are not kept in the project: the installer removes them
and replaces them with Fombok.

### Scenario 1: New empty project

This flow was validated on a new project created from scratch in the work
area: `flutter create` generated all platforms, `flutter pub add fombok`
resolved Fombok 1.0.1 from pub.dev, `dart run fombok start -g` finished green
in 40 seconds, and the watcher `dart run fombok start` was tested: saving
`lib/user.dart` generated 3 files, editing it regenerated 1 file, an
unannotated enum printed the error with the file name while the watcher kept
running, and after the fix generation resumed. The result below is a real test
run, not a theoretical example.

Create a new Flutter project and add Fombok from pub.dev:

```sh
flutter create my_app
cd my_app
flutter pub add fombok
```

Then run the installer once:

```sh
dart run fombok start -g
```

The command installs `build_runner` and the dependencies, writes `fombok.yaml`
and `build.yaml`, runs the first generation pass and exits with code 0. The
initial output is only `lib/fombok_generated/fombok_registry.dart`:

```text
Built with build_runner/aot in 40s; wrote 1 output.
Fombok is installed. Review fombok.yaml if you need to exclude something or adjust a file, then run "fombok start" to watch and regenerate on save.
```

Start the watcher in the foreground:

```sh
dart run fombok start
```

It prints:

```text
Starting the watcher. Keep this terminal open; Control C ends it.
Generating... No files changed.
```

Create a file `lib/user.dart` with an enum and a model:

```dart
import 'package:fombok/fombok.dart';

@FombokEnum()
enum UserStatus { active, blocked }

class User {
  final int? id;
  final String name;
  final UserStatus? status;
}
```

On save the watcher generates the enum codec, the model mapper and the
updated registry by itself:

```text
Generated 3 files: lib/fombok_generated/enums/user.generated.dart
lib/fombok_generated/fombok_registry.dart
lib/fombok_generated/models/user.generated.dart
```

Edit `lib/user.dart` and add one field; the watcher regenerates only the
affected file:

```text
Generated 1 file: lib/fombok_generated/models/user.generated.dart
```

If a saved file cannot be mapped, the watcher reports a clear message with
the file and how to fix it, then keeps watching without stopping or looping.
For an unannotated enum in `lib/broken_status.dart`:

```text
Generating... Error in lib/broken_status.dart: lib/broken_status.dart: enum BrokenStatus must declare the member fombokUnknown or carry @FombokEnum so an unknown back end value has a defined behavior. Add "fombokUnknown" to the enum, annotate the enum with @FombokEnum, or add the file to exclude in fombok.yaml.
```

After the file is fixed, generation resumes on the next save. A class with no
public field reports:

```text
Class X in lib/x.dart has no public field, so it cannot be mapped. Expose the fields or exclude the file in fombok.yaml.
```

Press Control C in the terminal to stop the watcher. Generation error messages
show only the error, the file and how to resolve it, with no internal decision
numbers and no references to the old libraries.

### Scenario 2: New or small project that still uses the old libraries

A small CRUD project that still has `dart_mappable`, `retrofit` and `dio`
starts the same way:

```sh
dart run fombok start -g
```

The CLI warns about the legacy libraries and their builders, asks for
confirmation and then removes `dart_mappable`, `retrofit`, `dio`,
`dart_mappable_builder` and `retrofit_generator`. It deletes the old generated
files (`*.mapper.dart` and the Retrofit `*.g.dart` files), cleans `part`
directives, imports and old annotations in the source files, writes
`fombok.yaml` and `build.yaml`, and lists the files that still import
`package:dio` so they can be migrated by hand.

The simple CRUD test front (`usertest`, a Flutter client for a Spring Boot
backend) followed this path. Its `fombok.yaml` keeps the infrastructure files
out of generation:

```yaml
# fombok.yaml: Fombok configuration.
version: 1

exclude:
  # Infrastructure files that are not models or @FombokApi clients.
  - lib/api/api_exception.dart
  - lib/api/api_services.dart
  - lib/controllers

# Enum-only files are discovered automatically and get their generated codec.
classes: []

generate:
  folder: lib/fombok_generated   # where the generated code lives
  mix: true                     # Mix and chaining generator family
  client: true                  # API client generator (false keeps your own dio)

generated_files_visible: false   # editor hiding only, never generation
```

A model uses `@FombokModel` and field annotations; the trimmed real
`lib/models/user.dart`:

```dart
import 'package:fombok/fombok.dart';

@FombokModel()
class User {
  final int? id;
  final String name;

  @Email()
  final String email;

  @Phone(localeField: 'locale')
  final String phone;

  @Cpf(optional: true)
  final String? cpf;

  @Date(localeField: 'locale')
  final FombokLocalDate birthDate;

  @Money(currencyField: 'currency', optional: true)
  final FombokMoney? income;

  final UserLocale? locale;
  final Currency? currency;
  final UserStatus? status;
  final UserRole? role;
}
```

An enum uses `@FombokEnum()`, as in `lib/models/user_status.dart`:

```dart
import 'package:fombok/fombok.dart' show FombokEnum;

@FombokEnum()
enum UserStatus { active, pendingPayment, blocked }
```

The HTTP contract uses `@FombokApi` with `@GET`, `@POST`, `@Path`, `@Body`
and `@Query`, as in `lib/api/user_api.dart`:

```dart
import 'package:fombok/fombok.dart';

import '../models/calendar_date_patch.dart';
import '../models/user.dart';
import '../models/user_request.dart';

@FombokApi()
abstract class UserApi {
  @GET('/users')
  Future<FombokPage<User>> listUsers({
    @Query('page') required int page,
    @Query('size') required int size,
    @Query('sort') required String sort,
  });

  @GET('/users/{id}')
  Future<User> getUser(@Path('id') int id);

  @POST('/users')
  Future<User> createUser(@Body() UserRequest body);

  @PUT('/users/{id}')
  Future<User> updateUser(@Path('id') int id, @Body() UserRequest body);

  @PATCH('/users/{id}')
  Future<User> patchUser(@Path('id') int id, @Body() CalendarDatePatch body);

  @DELETE('/users/{id}')
  Future<void> deleteUser(@Path('id') int id);
}
```

This flow was exercised on a small Flutter CRUD application (`usertest`) that
used `dart_mappable`, `retrofit` and `dio`. The `dart run fombok start -g`
command warned, removed the old libraries and their builders, deleted the old
generated files, cleaned `part` directives, imports and annotations, created
`fombok.yaml` and `build.yaml`, and the first build passed. The application
test suite was green with 94 tests, leaving only the list of manual
`package:dio` imports printed at the end of the command output.

In this scenario the first build passes: the project only had models and API
enums, already using `@FombokModel` and `@FombokEnum()`. The only remaining
manual work is the list of `package:dio` imports printed at the end of the
command output.

### Scenario 3: Migration of a real production project

A real production project has more code than models: UI enums, helpers,
localization, views, repositories and files that are not data models. If the
first `dart run fombok start -g` exits with code 1, that is not a library bug.
Fombok discovers every public class and enum under `lib/`; when it finds a
declaration it cannot map safely, it stops and lists the options instead of
guessing. The migration is iterative:

1. Run `dart run fombok start -g`.
2. Read the error or the list of options printed by the CLI.
3. Either add the file or folder to `exclude:` in `fombok.yaml`, or annotate a
   backend enum with `@FombokEnum()`.
4. Run `dart run fombok start -g` again and repeat until the command finishes
   green.

The command is always `dart run fombok start -g`; `fombok start -g` without
`dart run` does not exist. Generation error messages show only the error, the
file and how to resolve it, without internal decision numbers. In the real
migration an unannotated enum produces:

```text
Error in lib/foo_status.dart: lib/foo_status.dart: enum FooStatus must declare the member fombokUnknown or carry @FombokEnum so an unknown back end value has a defined behavior. Add "fombokUnknown" to the enum, annotate the enum with @FombokEnum, or add the file to exclude in fombok.yaml.
```

#### Example

A generic production project with `lib/data`, `lib/ui`, `lib/l10n` and helper
files configures the exclusions and annotates its backend enum:

```yaml
exclude:
  - lib/l10n
  - lib/data/repositories/cep_repository.dart
  - lib/data/models/product_listing.dart
  - lib/data/models/status_contact.dart
  - lib/core/error_messages.dart
  - lib/ui/enums/app_button_variant_enum.dart
  - lib/ui/enums/app_icon_enum.dart
  - lib/ui/enums/list_state_enum.dart
  - lib/ui/enums/product_release_enum.dart
  - lib/ui/enums/vacancy_area_enum.dart
  - lib/ui/enums/work_mode_enum.dart
```

```dart
import 'package:fombok/fombok.dart';

@FombokEnum()
enum ApiErrorEnum { badRequest, conflict, notFound, unknown }
```

#### Real migration

The production front `company_front` (Flutter Web for the Spartanus
institutional site) is the real migration reference. Its final state is Fombok
2.0.0 at commit `e35fbb5`. The migration started with:

```sh
flutter pub add fombok
dart run fombok start -g
```

The CLI removed `dart_mappable`, `retrofit`, `dio`, `dart_mappable_builder`
and `retrofit_generator`, deleted the old generated artifacts (16
`*.mapper.dart` and 6 Retrofit `*.g.dart`), cleaned `part` directives, imports,
annotations and mixins in 22 source files, and created `build.yaml`,
`fombok.yaml`, `fombok_translations.yaml` and `.vscode/settings.json`. The
iterative pass then excluded non-data files and annotated the four backend
enums, until the build finished green.

The final `fombok.yaml`:

```yaml
version: 1

exclude:
  - lib/l10n
  - lib/repositories
  - lib/enums/app_button_variant_enum.dart
  - lib/enums/app_icon_enum.dart
  - lib/enums/list_state_enum.dart
  - lib/enums/load_status_enum.dart
  - lib/enums/product_release_enum.dart
  - lib/enums/token_failure_enum.dart
  - lib/models/resume_file.dart
  - lib/routes/product_target.dart
  - lib/views/components/language_selector.dart
  - lib/views/product_page_copy.dart
  - lib/views/product_listing.dart
  - lib/views/status_notice.dart
  - lib/views/components/error_messages.dart

classes: []

generate:
  folder: lib/fombok_generated
  mix: false
  client: true
  translations: true
```

The four backend enums use `@FombokEnum()` with the open codec, so an unknown
value decodes to null:

`lib/enums/api_error_enum.dart`:

```dart
import 'package:fombok/fombok.dart';

@FombokEnum()
enum ApiErrorEnum {
  network,
  unavailable,
  unauthorized,
  notFound,
  validation,
  conflict,
  tooLarge,
  server,
  invalidResponse,
  notFoundResource,
  unknown,
}
```

`lib/enums/manchete_block_enum.dart`:

```dart
import 'package:fombok/fombok.dart';

@FombokEnum()
enum MancheteBlockEnum { paragraph, heading, quote }
```

`lib/enums/vacancy_area_enum.dart`:

```dart
import 'package:fombok/fombok.dart';

@FombokEnum()
enum VacancyAreaEnum { technology, product, research, commercial, other }
```

`lib/enums/work_mode_enum.dart`:

```dart
import 'package:fombok/fombok.dart';

@FombokEnum()
enum WorkModeEnum { remote, hybrid, onsite }
```

##### Generated API layer and models

The Company API layer lives in `lib/api/` with `@FombokApi()` interfaces; the
generated implementations live in `lib/fombok_generated/api/` and are built by
`ApiClient` with the site base URL:

```dart
import 'package:fombok/fombok.dart';

import '../models/product_list_response.dart';

@FombokApi()
abstract class ProductApi {
  @GET('/products')
  Future<ProductListResponse> list(
    @Query('page') int page,
    @Query('size') int size,
    @Query('locale') String? locale,
    @Header('Accept-Language') String? acceptLanguage,
  );

  @GET('/products/{slug}')
  Future<dynamic> findBySlug(
    @Path('slug') String slug,
    @Query('locale') String? locale,
    @Header('Accept-Language') String? acceptLanguage,
  );

  @GET('/products/{slug}/plans')
  Future<dynamic> plans(
    @Path('slug') String slug,
    @Query('locale') String? locale,
    @Header('Accept-Language') String? acceptLanguage,
  );
}
```

```dart
static ProductApi productApi() => ProductApiFombokClient(baseUrl: baseUrl);
static MancheteApi mancheteApi() => MancheteApiFombokClient(baseUrl: baseUrl);
static VacancyApi vacancyApi() => VacancyApiFombokClient(baseUrl: baseUrl);
static LeadApi leadApi() => LeadApiFombokClient(baseUrl: baseUrl);
```

The models are annotated with `@FombokModel()`, and the field annotations
mirror the backend DTOs without a fixed Portuguese `message`:

```dart
import 'package:fombok/fombok.dart';

import 'package:company_front/models/postal_address.dart';

@FombokModel()
@FullConstructor()
@Translations()
class Lead {
  @Size(max: 120)
  final String name;

  @Size(max: 255)
  final String? tradeName;

  @MessageBack()
  @NotNull()
  @Cnpj()
  final String? cnpj;

  @MessageBack()
  @Size(max: 255)
  final String? representativeName;

  @MessageBack()
  @Email(optional: true)
  @Size(max: 254)
  final String? contactEmail;

  @MessageBack()
  @Phone(locale: 'pt-BR', optional: true)
  @Size(max: 24)
  final String? contactPhone;

  @MessageBack()
  @Phone(locale: 'pt-BR', optional: true)
  @Size(max: 255)
  final String? secondContact;

  @FieldDefault(false)
  final bool cnpjConfirmed;

  @NotNull()
  final int? productId;
  final int? planId;

  @NotNull()
  final String? origin;

  final bool consentAccepted;
  final PostalAddress? address;

  const Lead({
    required this.name,
    this.tradeName,
    this.cnpj,
    this.representativeName,
    this.contactEmail,
    this.contactPhone,
    this.secondContact,
    this.cnpjConfirmed = false,
    this.productId,
    this.planId,
    this.origin,
    required this.consentAccepted,
    this.address,
  });
}
```

`PostalAddress` uses the same pattern with `@PostalCode(locale: 'pt-BR')`,
`@Pattern(r'^\d{5}-?\d{3}$')`, `@Size`, `@NotNull` and `@MessageBack()` on
the CEP, street, number, city and state fields.

The pagination keeps the Company envelope names and the zero or one based
values of the API through `PageSlice<T>` and the response models
`ProductListResponse`, `MancheteListResponse` and `VacancyListResponse`:

```dart
@FombokModel()
@FullConstructor()
class ProductListResponse {
  final List<Map<String, dynamic>>? products;
  final int? page;
  final int? size;
  final int? total;

  const ProductListResponse({this.products, this.page, this.size, this.total});
}
```

`PageSlice` uses `defaultPageSize = 25` and `PageSlice.fromResponse(...)` reads
`page`, `size` and `total` from those Company envelopes.

The capture `LeadSheet` uses a `Form` with its `GlobalKey<FormState>` and 11
`FombokTextField` fields across the two models: `Lead` (`representativeName`,
`contactEmail`, `contactPhone`, `secondContact`, `cnpj`, `name`) and
`PostalAddress` (`cep`, `street`, `number`, `state`, `city`). The `_LeadField`
wrapper builds each input:

```dart
FombokTextField(
  modelKey: widget.modelKey,
  field: widget.field,
  initialValue: widget.initialValue,
  enabled: !widget.readOnly,
  typeError: FombokTypeError.server,
  placeholder: widget.hint,
  onChanged: widget.onChanged,
  onSaved: widget.onSaved,
)
```

##### Constructors generated by Fombok 2.0.0

All 15 Company models use the constructor annotations and no manual
constructor: `@FullConstructor()` on `ApiError`, `CompanyRecord`, `Lead`,
`Manchete`, `MancheteListResponse`, `PageSlice`, `Plan`, `PostalAddress`,
`Product`, `ProductListResponse`, `SiteLanguage`, `Vacancy` and
`VacancyListResponse` (13 models), and `@CompulsoryConstructor()` on the
all-required `CepAddress` and `MancheteBlock` (2 models). Fields that had
defaults keep them through `@FieldDefault(...)`:
`cnpjConfirmed = false`, `showAccess = true`, `hasPublishedPrice = false`,
empty `plans`, `viewsCount = 0`, empty `body`, `readingMinutes = 4`,
`translated = true`, `isComplete = false`, `area = VacancyAreaEnum.other`,
`workMode = WorkModeEnum.remote`, empty `expectations` and `benefits`,
`openings = 1`.

`Product` before, at the `dart_mappable` baseline `703d9f1` (other fields
omitted):

```dart
@MappableClass()
class Product with ProductMappable {
  final bool showAccess;
  final bool hasPublishedPrice;
  final List<Plan> plans;

  Product({
    this.showAccess = true,
    this.hasPublishedPrice = false,
    this.plans = const <Plan>[],
  });
}
```

`Product` after, at `e35fbb5`:

```dart
@FombokModel()
@FullConstructor()
class Product {
  @FieldDefault(true)
  final bool showAccess;
  @FieldDefault(false)
  final bool hasPublishedPrice;
  @FieldDefault(const <Plan>[])
  final List<Plan> plans;

  const Product({
    this.showAccess = true,
    this.hasPublishedPrice = false,
    this.plans = const <Plan>[],
  });
}
```

`Lead` before, at `703d9f1` (other fields omitted):

```dart
@MappableClass()
class Lead with LeadMappable {
  final bool cnpjConfirmed;

  Lead({
    this.cnpjConfirmed = false,
  });

  factory Lead.fromJson(Map<String, dynamic> json) => LeadMapper.fromMap(json);
}
```

`Lead` after, at `e35fbb5`: the full model above, with `@FombokModel()`,
`@FullConstructor()`, `@Translations()`, `@FieldDefault(false)` on
`cnpjConfirmed`, no `fromJson` factory and the synced `const Lead(...)`
constructor. The CLI runs the constructor sync on `dart run fombok start -g`
and on each `dart run fombok start` build; ownership lives in
`.dart_tool/fombok/constructors.json`.

##### Back-end message translations

The final `fombok.yaml` sets `generate.translations: true`; the CLI created
`fombok_translations.yaml` and the builder generates
`lib/fombok_generated/translations/fombok_translations.generated.dart`.
`@Translations()` is on `Lead` and `PostalAddress`, so their descriptors
translate the stored `FombokServerErrors` message with the active Flutter
locale (`pt` resolves to `pt-BR`, `zh` to `zh-Hans`; `en` and `es` keep their
tags) and fall back to the original English message. The real keys are the
messages the Company backend emits, including the Portuguese CNPJ lookup
sentence kept verbatim as the key:

```yaml
en:
  "One or more fields are invalid.": "One or more fields are invalid."
  "A field is invalid in the current state.": "A field is invalid in the current state."
  "The request conflicts with the current state.": "The request conflicts with the current state."
  "An unknown field was sent.": "An unknown field was sent."
  "An enumerator value is not in the closed set.": "An enumerator value is not in the closed set."
  "Não foi possível consultar o CNPJ agora. Confira o número digitado e tente novamente em instantes.": "We could not look up the CNPJ right now. Check the number you entered and try again in a few moments."

pt-BR:
  "One or more fields are invalid.": "Um ou mais campos são inválidos."
  "A field is invalid in the current state.": "Um campo é inválido no estado atual."
  "The request conflicts with the current state.": "A solicitação está em conflito com o estado atual."
  "An unknown field was sent.": "Um campo desconhecido foi enviado."
  "An enumerator value is not in the closed set.": "Um valor de enumeração não pertence ao conjunto fechado."
  "Não foi possível consultar o CNPJ agora. Confira o número digitado e tente novamente em instantes.": "Não foi possível consultar o CNPJ agora. Confira o número digitado e tente novamente em instantes."

es:
  "One or more fields are invalid.": "Uno o más campos son inválidos."
  "A field is invalid in the current state.": "Un campo no es válido en el estado actual."
  "The request conflicts with the current state.": "La solicitud entra en conflicto con el estado actual."
  "An unknown field was sent.": "Se envió un campo desconocido."
  "An enumerator value is not in the closed set.": "Un valor de enumeración no pertenece al conjunto cerrado."
  "Não foi possível consultar o CNPJ agora. Confira o número digitado e tente novamente em instantes.": "No fue posible consultar el CNPJ ahora. Comprueba el número introducido e inténtalo de nuevo en unos instantes."

zh-Hans:
  "One or more fields are invalid.": "一个或多个字段无效。"
  "A field is invalid in the current state.": "某个字段在当前状态下无效。"
  "The request conflicts with the current state.": "该请求与当前状态冲突。"
  "An unknown field was sent.": "发送了未知字段。"
  "An enumerator value is not in the closed set.": "枚举值不在封闭集合中。"
  "Não foi possível consultar o CNPJ agora. Confira o número digitado e tente novamente em instantes.": "现在无法查询 CNPJ。请核对输入的号码，稍后再试。"
```

##### Honest line counts

The Company manual scope did not shrink against the old stack. At `e35fbb5`
the README of Company reports 57 manual files and 5,175 lines in the migration
scope, +387 lines (+8.08%) against baseline `703d9f1`, and 36 generated files
and 4,793 lines, +1,520 lines (+46.44%). The growth is real and has named
causes: the capture sheet gained 358 lines, the `@FombokApi` layer added 206
lines, the generated constructor annotations and synced constructors added
111 lines and the pagination envelopes added 50 lines, partly offset by the
removal of 264 lines of manual rules and masks (`contact_rules.dart`,
`document_rules.dart`, `input_masks.dart`), and the enums, touched controllers
and `product_repository.dart` also shrank. The generated code is larger because
Fombok emits mappers, enum codecs, field descriptors, API clients, the
translation map and one descriptor file per model side by side. Do not read
the total as a reduction claim; the reductions are only where they were
measured.

The Company repository records 1,171 tests passing at `e35fbb5`.

## How it was applied in the reference application

The reference application is a Flutter front consuming a Spring Boot backend
with PostgreSQL. The library is applied across its models, API layer, forms,
listing screens, calendar screen and validation playground. The shortcuts
below come from the current application code, trimmed for the README and with
user-facing strings translated to English; the messages in the annotations
serve only as examples, the real application shows localized messages.

| Fombok feature | Where it is applied | What it does there |
| --- | --- | --- |
| `fombok.yaml` | project root | Excludes infrastructure files, sets `lib/fombok_generated`, enables Mix and the HTTP client, hides generated files in the editor |
| `@FombokModel` | `lib/models/` (User, UserRequest, Address, AddressRequest, CalendarDatePatch, CalendarTestFields, DocumentNumberFields, PlaygroundFields) | Generates mapper, JSON, `copyWith` and field descriptors |
| `@FombokEnum` | `lib/models/` (UserStatus, UserRole, UserLocale, Currency, DocumentType) | Generates UPPER_SNAKE codec and open-enum `when` with `fombokUnknown` |
| Field annotations `@NotNull`, `@Size`, `@Email` | UserRequest, Address, AddressRequest, PlaygroundFields, DocumentNumberFields | Local validation and error messages on the fields |
| `@Phone` | User, UserRequest, PlaygroundFields | Phone mask, DDI/DDD/type rules, locale from `localeField` or fixed locale |
| `@PostalCode` | Address, AddressRequest, PlaygroundFields | Postal code mask and country rule, locale from `localeField` or fixed locale |
| `@Cpf`, `@Cnpj` | User, UserRequest, PlaygroundFields, DocumentNumberFields | Document mask and check digits |
| `@Ssn`, `@Ein`, `@Dni`, `@Nie`, `@Siren`, `@Siret`, `@JpCorporateNumber`, `@CnUnifiedSocialCreditCode` | DocumentNumberFields | International document masks and rules selected by the document type dropdown |
| `@Date` | User, UserRequest, CalendarTestFields, PlaygroundFields | Locale date mask and date rule; calendar presentation stays on the widget |
| `@Money` | User, UserRequest, PlaygroundFields | Money mask, currency and scale, with `currency` or dynamic `currencyField` |
| `@MessageBack` | UserRequest (email, cpf, birthDate), AddressRequest (cep) | Field shows the back-end message from `FombokServerErrors` |
| `@FombokApi` | `lib/api/user_api.dart`, `lib/api/address_api.dart` | Generates typed clients for GET, POST, PUT, PATCH and DELETE |
| `FombokServerErrors` | `user_form_screen.dart`, `address_form_screen.dart` | Clears and fills per-field back-end messages per model |
| `FombokModelValues` | `user_form_screen.dart`, `address_form_screen.dart`, `calendar_test_screen.dart` | Publishes `locale`, `currency` and calendar locale at runtime |
| `FombokTextField` | user form, address form, playground, calendar screen | Resolves descriptor by `modelKey` and `field`, masks, validates and parses |
| Graphic calendar parameters | `calendar_test_screen.dart` | `graphicCalendar`, locale, colors, font family, database type, mark style, icon |
| `FombokPage` and paging | `user_api.dart`, `address_api.dart`, controllers and list screens | Reads the Spring page envelope and drives the pager |
| Value objects | models, forms, list tiles | `FombokLocalDate`, `FombokMoney`, `FombokPhoneNumber`, `FombokCpf`, `FombokPostalCodeValue`, document formatters |
| Generated folders | `lib/fombok_generated/` | Models, enums, validations, API clients, chaining and registry |

### Configuration: fombok.yaml

```yaml
version: 1

exclude:
  - lib/api/api_exception.dart
  - lib/api/api_services.dart
  - lib/controllers

classes: []

generate:
  folder: lib/fombok_generated
  mix: true
  client: true

generated_files_visible: false
```

The exclusion list keeps the infrastructure files out of generation; enum-only
files are discovered automatically; `generate.client: true` generates the HTTP
clients. At startup the application calls the generated registration:

```dart
import 'fombok_generated/fombok_registry.dart';

void initializeMappers() {
  fombokRegisterFieldDescriptors();
  ModelsUserStatusUserStatusFombokCodec.ensureInitialized();
  ModelsUserRoleUserRoleFombokCodec.ensureInitialized();
  ModelsUserLocaleUserLocaleFombokCodec.ensureInitialized();
  ModelsDocumentTypeDocumentTypeFombokCodec.ensureInitialized();
  ModelsCurrencyCurrencyFombokCodec.ensureInitialized();
  UserMapper.ensureInitialized();
  UserRequestMapper.ensureInitialized();
  AddressMapper.ensureInitialized();
  AddressRequestMapper.ensureInitialized();
  FieldErrorMapper.ensureInitialized();
  ApiErrorMapper.ensureInitialized();
  DocumentNumberFieldsMapper.ensureInitialized();
  PlaygroundFieldsMapper.ensureInitialized();
}
```

`main()` calls `initializeMappers()` before `runApp`, and the tests call it
before using mappers, codecs or `FombokTextField`. The models library imports
the generated registry once and re-exports it, so the screens never import
generated files directly.

### Models and field annotations

`User` is the response model. It shows the document, phone, date and money
rules together with open enums in nullable fields:

```dart
@FombokModel()
class User {
  final int? id;
  final String name;

  @Email()
  final String email;

  @Phone(localeField: 'locale')
  final String phone;

  @Cpf(optional: true)
  final String? cpf;

  @Date(localeField: 'locale')
  final FombokLocalDate birthDate;

  final FombokLocalDate? calendarDate;

  @Money(currencyField: 'currency', optional: true)
  final FombokMoney? income;

  final UserLocale? locale;
  final Currency? currency;
  final DocumentType? documentType;
  final String? documentNumber;
  final UserStatus? status;
  final UserRole? role;
  final String? createdAt;
  final String? updatedAt;
  // constructor omitted
}
```

`UserRequest` is the form and request body model. It carries the constraints,
the localized messages and the `@MessageBack` markers:

```dart
@FombokModel()
class UserRequest {
  @NotNull(message: 'Name is required')
  @Size(min: 1, max: 120, message: 'Name is too long')
  final String name;

  @NotNull(message: 'Email is required')
  @Email(message: 'Invalid email')
  @MessageBack()
  final String email;

  @NotNull(message: 'Phone is required')
  @Phone(
    localeField: 'locale',
    ddi: true,
    ddd: true,
    type: FombokPhoneType.mobile,
    message: 'Invalid phone',
  )
  final String phone;

  @MessageBack()
  @Cpf(optional: true, message: 'Invalid CPF')
  final String? cpf;

  @MessageBack()
  @NotNull(message: 'Birth date is required')
  @Date(localeField: 'locale', message: 'Invalid date')
  final FombokLocalDate birthDate;

  final UserLocale locale;
  final Currency currency;
  final DocumentType? documentType;
  final String? documentNumber;

  @Money(currencyField: 'currency', optional: true, message: 'Invalid amount')
  final FombokMoney? income;

  final UserStatus status;
  final UserRole role;
  // constructor omitted
}
```

`AddressRequest` applies `@PostalCode` with `localeField`, `@NotNull`,
`@Size` and `@MessageBack` on the postal code:

```dart
@FombokModel()
class AddressRequest {
  @MessageBack()
  @NotNull(message: 'Postal code is required')
  @PostalCode(localeField: 'locale', message: 'Invalid postal code')
  final String cep;

  @NotNull(message: 'Number is required')
  @Size(min: 1, max: 20, message: 'Number is too long')
  final String number;

  final String? complement;
  final String? street;
  final String? neighborhood;
  final String? city;
  final String? state;
  final UserLocale locale;
  // constructor omitted
}
```

`DocumentNumberFields` is a validation-only model whose fields cover every
supported document type; the user form selects the field by
`field: _documentType!.name`:

```dart
@FombokModel()
class DocumentNumberFields {
  @NotNull(message: 'Document number is required')
  @Cpf(message: 'Invalid CPF')
  final String? cpf;

  @NotNull(message: 'Document number is required')
  @Cnpj(message: 'Invalid CNPJ')
  final String? cnpj;

  @NotNull(message: 'Document number is required')
  @Ssn(message: 'Invalid SSN')
  final String? ssn;

  @NotNull(message: 'Document number is required')
  @Ein(message: 'Invalid EIN')
  final String? ein;

  @NotNull(message: 'Document number is required')
  @Dni(message: 'Invalid DNI')
  final String? dni;

  @NotNull(message: 'Document number is required')
  @Nie(message: 'Invalid NIE')
  final String? nie;

  @NotNull(message: 'Document number is required')
  @Siren(message: 'Invalid SIREN')
  final String? siren;

  @NotNull(message: 'Document number is required')
  @Siret(message: 'Invalid SIRET')
  final String? siret;

  @NotNull(message: 'Document number is required')
  @JpCorporateNumber(message: 'Invalid corporate number')
  final String? jpCorporateNumber;

  @NotNull(message: 'Document number is required')
  @CnUnifiedSocialCreditCode(message: 'Invalid unified code')
  final String? cnUnifiedSocialCreditCode;
  // constructor omitted
}
```

`PlaygroundFields` exercises one fixed locale per field, email, CNPJ, CPF,
JPY money with scale 0 and the date, phone and postal code rules of the six
locales:

```dart
@FombokModel()
class PlaygroundFields {
  @Cpf(optional: true, message: 'Invalid CPF')
  final String? cpf;

  @Cnpj(message: 'Invalid CNPJ')
  @NotNull(message: 'CNPJ is required')
  final String? cnpj;

  @Email(message: 'Invalid email')
  @NotNull(message: 'Email is required')
  final String? email;

  @Money(currency: 'JPY', scale: 0, optional: true, message: 'Invalid amount')
  final FombokMoney? moneyJpy;

  @Phone(locale: 'pt-BR', message: 'Invalid phone')
  @NotNull(message: 'Phone is required')
  final String? phonePtBr;
  // phoneEn, phoneEs, phoneFr, phoneJa, phoneZh follow the same pattern

  @PostalCode(locale: 'pt-BR', message: 'Invalid postal code')
  @NotNull(message: 'Postal code is required')
  final String? postalPtBr;
  // postalEn, postalEs, postalFr, postalJa, postalZh

  @Date(locale: 'pt-BR', message: 'Invalid date')
  @NotNull(message: 'Date is required')
  final String? datePtBr;
  // dateEn, dateEs, dateFr, dateJa, dateZh
}
```

`CalendarTestFields` and `CalendarDatePatch` hold only date rules; the calendar
look is passed to the widget:

```dart
@FombokModel()
class CalendarTestFields {
  final String locale;

  @Date(localeField: 'locale', optional: true, message: 'Invalid date')
  final FombokLocalDate? calendarDate;

  @Date(locale: 'pt-BR', optional: true)
  final FombokLocalDate? colorDefault;
  // one field per calendar scenario: colors, locales, mark style, database
}

@FombokModel()
class CalendarDatePatch {
  final FombokLocalDate? calendarDate;
  const CalendarDatePatch({this.calendarDate});
}
```

`@Date` carries only the date rule (`locale`, `localeField`, `optional`,
`message`). Calendar options live on `FombokTextField` (decision 0091).

### Enums and tolerant decoding

Five enums use `@FombokEnum` and serialize as UPPER_SNAKE. None declares
`fombokUnknown`, so an unknown value decodes to null in the nullable model
fields:

```dart
@FombokEnum()
enum UserStatus { active, pendingPayment, blocked }

@FombokEnum()
enum UserRole { admin, seller, buyer }

@FombokEnum()
enum UserLocale { ptBr, en, es, fr, ja, zh }

@FombokEnum()
enum Currency { brl, usd, eur, jpy, cny }

@FombokEnum()
enum DocumentType {
  cpf, cnpj, ssn, ein, dni, nie, siren, siret,
  jpCorporateNumber, cnUnifiedSocialCreditCode,
}
```

The generated open-enum `when` is used in `lib/models/labels.dart`; the
`fombokUnknown` branch handles a raw value the backend sent and the app does
not know:

```dart
extension UserStatusLabel on UserStatus? {
  String get label => when(
    active: () => 'Active',
    pendingPayment: () => 'Pending payment',
    blocked: () => 'Blocked',
    fombokUnknown: (_) => 'Unknown',
  );
}
```

### Value objects in models, forms and lists

The application uses Fombok value objects for display and parsing:

```dart
// User: formatted phone and CPF for display
String get formattedPhone =>
    FombokPhoneNumber.tryParse(
      phone,
      locale: locale?.fombokLocale ?? FombokLocale.ptBr,
    )?.national ??
    phone;

String? get formattedCpf =>
    cpf == null ? null : (FombokCpf.tryParse(cpf!)?.formatted ?? cpf);

// Address: postal code mask and rule of the address locale
FombokLocale get _fombokLocale => locale?.fombokLocale ?? FombokLocale.ptBr;
String get formattedCep => FombokPostalCodeValue.format(cep, _fombokLocale);
bool get hasValidCep => FombokPostalCodeValue.isValid(cep, _fombokLocale);

// User form: parsed date and parsed money
final local = parsed == null ? null : FombokLocalDate.parse(parsed);
final wire = FombokMoneyRule.parse(
  _incomeText,
  currency: _currency.code,
  scale: _currency.scale,
);
final money = wire == null ? null : FombokMoney.parse(wire, currency: _currency.code);

// User list tile: date and money output formats
final birth = FombokDateRule.formatOutput(
  user.birthDate,
  pattern: user.locale?.datePattern ?? 'dd/MM/yyyy',
);
final income = FombokMoneyRule.formatOutput(
  user.income,
  currency: user.currency?.code ?? 'BRL',
  scale: user.currency?.scale ?? 2,
);
```

Document formatters in `labels.dart` switch on `DocumentType` and call
`FombokCpf.format`, `FombokCnpj.format`, `FombokSsn.format`, `FombokEin.format`,
`FombokDni.format`, `FombokNie.format`, `FombokSiren.format`,
`FombokSiret.format`, `FombokJpCorporateNumber.format` and
`FombokCnUnifiedSocialCreditCode.format`.

### API contracts with @FombokApi

The user API shows `@GET`, `@POST`, `@PUT`, `@PATCH`, `@DELETE`, `@Path`,
`@Body`, `@Query` and `FombokPage`:

```dart
@FombokApi()
abstract class UserApi {
  @GET('/users')
  Future<FombokPage<User>> listUsers({
    @Query('page') required int page,
    @Query('size') required int size,
    @Query('sort') required String sort,
  });

  @GET('/users/{id}')
  Future<User> getUser(@Path('id') int id);

  @POST('/users')
  Future<User> createUser(@Body() UserRequest body);

  @PUT('/users/{id}')
  Future<User> updateUser(@Path('id') int id, @Body() UserRequest body);

  @PATCH('/users/{id}')
  Future<User> patchUser(@Path('id') int id, @Body() CalendarDatePatch body);

  @DELETE('/users/{id}')
  Future<void> deleteUser(@Path('id') int id);
}
```

The address API adds nested paths and a path parameter on every method:

```dart
@FombokApi()
abstract class AddressApi {
  @GET('/users/{userId}/addresses')
  Future<FombokPage<Address>> listAddresses(
    @Path('userId') int userId, {
    @Query('page') required int page,
    @Query('size') required int size,
    @Query('sort') required String sort,
  });

  @GET('/users/{userId}/addresses/{id}')
  Future<Address> getAddress(@Path('userId') int userId, @Path('id') int id);

  @POST('/users/{userId}/addresses')
  Future<Address> createAddress(
    @Path('userId') int userId,
    @Body() AddressRequest body,
  );

  @PUT('/users/{userId}/addresses/{id}')
  Future<Address> updateAddress(
    @Path('userId') int userId,
    @Path('id') int id,
    @Body() AddressRequest body,
  );

  @DELETE('/users/{userId}/addresses/{id}')
  Future<void> deleteAddress(@Path('userId') int userId, @Path('id') int id);
}
```

`ApiServices` constructs the generated clients with the configured base URL;
each client creates its own internal HTTP client and Dio is not exported:

```dart
factory ApiServices.create({String? baseUrl}) {
  final url = ApiConfig.normalizeBaseUrl(baseUrl ?? ApiConfig.baseUrl);
  return ApiServices(
    users: UserApiFombokClient(baseUrl: url),
    addresses: AddressApiFombokClient(baseUrl: url),
  );
}
```

The base URL is read from `--dart-define=API_BASE_URL` with
`http://localhost:8085/api/v1` as the default. HTTP failures surface as the
error shape thrown by the generated client; `ApiException.from` reads the
back-end envelope `{code, message, errors: [{field, message}], correlationId}`
structurally and exposes `errorsByField` for the forms.

### FombokTextField in the forms

The forms use these widget parameters:

| Parameter | Use in the reference application |
| --- | --- |
| `key` | Stable test keys and form field identity |
| `modelKey` | `UserRequest`, `AddressRequest`, `DocumentNumberFields`, `PlaygroundFields`, `CalendarTestFields` |
| `field` | Field name in the model; `DocumentNumberFields` uses the document type name |
| `initialValue` | Existing record value on edit, or prepared date and money objects |
| `enabled` | Locks the address fields when the record is saved |
| `onChanged` | Clears the local server error and updates parsed date, money or locale state |
| `onSaved` | Collects the masked text when the form validates and saves |
| `validateKey` | `FombokValidateKey.typing` in the validation playground |
| `graphicCalendar` and calendar parameters | Calendar screen, listed in the next subsection |

The visible label sits outside the widget in `LabeledField`; `FombokTextField`
has no label parameter and draws the locale-aware placeholder supplied by the
descriptor. A standard field in the user form:

```dart
FombokTextField(
  key: _emailKey,
  modelKey: 'UserRequest',
  field: 'email',
  initialValue: user?.email,
  onChanged: (_) => _clearFieldError('email'),
  onSaved: (value) => _email = value ?? '',
)
```

The date field parses the masked text through `FombokFieldValue.parsed`:

```dart
FombokTextField(
  key: _birthDateKey,
  modelKey: 'UserRequest',
  field: 'birthDate',
  initialValue: _dateInitial,
  onChanged: (value) {
    final parsed = value.parsed;
    final local = parsed == null ? null : FombokLocalDate.parse(parsed);
    _birthDate = local;
    _dateInitial = local;
    _clearFieldError('birthDate');
  },
)
```

The money field updates from the parsed amount and applies the selected
currency:

```dart
FombokTextField(
  key: const ValueKey('user_form_income'),
  modelKey: 'UserRequest',
  field: 'income',
  initialValue: user?.income,
  onChanged: (value) {
    _incomeText = value.text;
    final parsed = value.parsed;
    _income = parsed == null
        ? null
        : FombokMoney.parse(parsed, currency: _currency.code);
    _clearFieldError('income');
  },
)
```

The document number field switches descriptor by the selected document type:

```dart
FombokTextField(
  key: ValueKey('user_form_document_number_${_documentType!.name}'),
  modelKey: 'DocumentNumberFields',
  field: _documentType!.name,
  initialValue: user?.documentType == _documentType
      ? user?.documentNumber
      : null,
  onChanged: (_) => _clearFieldError('documentNumber'),
  onSaved: (value) => _documentNumber = value ?? '',
)
```

The address form locks fields after save (`enabled: !_saved`) and validates
the postal code with the address locale:

```dart
FombokTextField(
  key: _cepKey,
  modelKey: 'AddressRequest',
  field: 'cep',
  enabled: !_saved,
  initialValue: _savedAddress?.cep ?? widget.address?.cep,
  onChanged: (_) => _clearFieldError('cep'),
  onSaved: (value) => _cep = value ?? '',
)
```

The validation playground triggers validation while typing:

```dart
FombokTextField(
  key: key,
  modelKey: 'PlaygroundFields',
  field: field,
  validateKey: FombokValidateKey.typing,
)
```

The form saves with `_formKey.currentState!.validate()`, then `save()` runs the
`onSaved` callbacks, and the form builds `UserRequest` or `AddressRequest`
from those values. Editing fills `initialValue` from the loaded record;
optional fields send null when empty.

### Dynamic locale and currency with FombokModelValues

The forms publish the runtime values used by `localeField` and
`currencyField`:

```dart
void _publishModelValues() {
  FombokModelValues.set('UserRequest', 'locale', _locale.code);
  FombokModelValues.set('UserRequest', 'currency', _currency.code);
}

FombokModelValues.set('AddressRequest', 'locale', _locale.code);
FombokModelValues.set('CalendarTestFields', 'locale', value);
```

`FombokModelValues.clearModel('UserRequest')` runs in `dispose`, and the same
pattern is used for `AddressRequest` and `CalendarTestFields`. When the user
changes the locale or currency dropdown, the form updates the state and calls
`FombokModelValues.set` again; the generated descriptors of the phone, postal
code, date and money fields resolve the new value and the widgets rebuild
their mask, rule and placeholder.

### Calendar screen and graphic calendar parameters

The primary calendar field lives in the reference user record as
`calendarDate` and is saved with `PATCH` through `CalendarDatePatch`:

```dart
Future<void> _save({bool clear = false}) async {
  final updated = await widget.api.users.patchUser(
    widget.userId,
    CalendarDatePatch(calendarDate: clear ? null : _calendarDate),
  );
  setState(() {
    _calendarDate = updated.calendarDate;
    _initialValue = updated.calendarDate;
    _fieldGeneration++;
  });
}
```

Every scenario field passes its calendar configuration on the widget, never on
the `@Date` annotation:

```dart
FombokTextField(
  key: ValueKey('calendar_field_${scenario.field}'),
  modelKey: 'CalendarTestFields',
  field: scenario.field,
  initialValue: initialValue,
  graphicCalendar: true,
  calendarLocale: scenario.calendarLocale,
  calendarBackgroundColor: scenario.backgroundColor,
  calendarArrowColor: scenario.arrowColor,
  calendarFontColor: scenario.fontColor,
  calendarFontFamily: scenario.fontFamily,
  calendarMarkStyle: scenario.markStyle,
  databaseType: scenario.databaseType,
  calendarIcon: scenario.calendarIcon,
  calendarIconColor: scenario.calendarIconColor,
)
```

The scenarios in `CalendarTestScreen` cover the default palette, individual
and combined colors, all six calendar locales plus `zh-chinese` and
`zh-lunar`, the `ring`, `double`, `bold` and `sharp` mark styles, the
`dart`, `postgres`, `mysql`, `mariadb`, `sqlserver` and `oracle` database
types, the internal icon, the icon colors and the external icon case. The
primary field drops the locale through `FombokModelValues` and reads the
selected date from `FombokFieldValue.parsed` into `FombokLocalDate.parse`.

### Back-end validation messages per field

`FombokServerErrors` clears and fills the back-end message channel of a
model. The form clears it on start, before sending and on dispose, and fills
it from `errorsByField` when the save fails:

```dart
FombokServerErrors.clearModel('UserRequest');
final error = await _controller.saveUser(
  id: widget.user?.id,
  request: request,
);
if (error == null) {
  Navigator.of(context).pop<int>(_controller.lastSavedUserId ?? widget.user?.id);
  return;
}
FombokServerErrors.setFrom('UserRequest', error.errorsByField);
```

The address form remaps the ViaCEP lookup field messages to `cep` before
calling `FombokServerErrors.setFrom('AddressRequest', raw)`. On the model
side, `@MessageBack()` marks the fields that render the back-end text: email,
CPF and birth date in `UserRequest`, postal code in `AddressRequest`. A field
shows the back-end message under the field and clears it when the user edits
the value. Local validation runs first and stops an invalid form before the
request leaves the app.

### Translated back-end messages (decision 0094)

With `generate.translations: true` in `fombok.yaml`, the CLI creates the
global translation file `fombok_translations.yaml` at the project root when
`fombok start -g` or `fombok start` runs and the file does not exist yet. The
file is organized by language tag; each key is the message exactly as the back
end sends it in English and each value is its translation:

```yaml
en:
  "Email already in use": "Email already in use"
pt-BR:
  "Email already in use": "E-mail já está em uso"
es:
  "Email already in use": "El correo ya está en uso"
zh-Hans:
  "Email already in use": "邮箱已被使用"
```

The template written on start has comments, the four language blocks and an
empty map for each language, and it is never overwritten, so the developer's
translations stay untouched. Extra language blocks are accepted. `pt` and
every `pt-*` tag resolve to `pt-BR`, `zh` and every `zh-*` tag resolve to
`zh-Hans`, and `en` and `es` keep their tags; a message missing from a
language, or an empty translation, falls back to the original English
message. A field with several back-end messages joined by a line break
translates each line.

The builder reads `fombok_translations.yaml` and generates
`lib/fombok_generated/translations/fombok_translations.generated.dart` with
`fombokTranslationsMap` and `fombokRegisterTranslations()`. The registry
re-exports it and `fombokRegisterFieldDescriptors()` calls
`fombokRegisterTranslations()`, so the normal startup call already registers
the map. The file is added to the `build.yaml` target sources when
`translations: true`, and the watcher `fombok start` watches
`fombok_translations.yaml`: editing and saving the YAML regenerates the map
without restarting. An invalid YAML or a wrong shape stops the build with a
readable error naming `fombok_translations.yaml`, the line and how to fix it.
With `translations: false` (the default) nothing changes: no YAML file is
created and no translation code is generated.

Put `@Translations()` on the model class next to `@FombokModel()` to opt in to
the translated back-end messages of that class:

```dart
@FombokModel()
@Translations()
class UserRequest {
  @MessageBack()
  @Email()
  final String email;

  @NotNull(message: 'Informe o nome')
  final String name;
}
```

Without `@Translations()`, a field with `@MessageBack()` or
`messageBack: true` shows the stored back-end message exactly as it arrived.
With `@Translations()`, the generated descriptors of the class carry
`translatesServerMessages: true` and `FombokTextField` resolves the stored
message of `FombokServerErrors` through `FombokTranslations` using the active
Flutter locale (`Localizations.maybeLocaleOf(context)`), with no new widget
parameter and no code in the screen. When the key is absent, or when the
translation map is not registered (for example with `translations: false`),
the original English message is shown, so the annotation never breaks the
build. `FombokTranslations.normalizeLanguageTag` documents the tag
normalization and `FombokTranslations.translate(message, localeTag: ...)` can
be called directly outside a widget.

### Paginated listing with FombokPage

`UserApi.listUsers` and `AddressApi.listAddresses` return `FombokPage<T>`.
Each controller converts the page into the app `PagedResult`:

```dart
class UserController extends PagedController<User> {
  UserController(this._api, {super.pageSize});

  final UserApi _api;
  static const String _sort = 'name,asc';

  @override
  Future<PagedResult<User>> fetchPage(int page, int size) async {
    final pageResult = await _api.listUsers(
      page: page,
      size: size,
      sort: _sort,
    );
    return PagedResult<User>(
      content: pageResult.content,
      totalElements: pageResult.totalElements,
      totalPages: pageResult.totalPages,
      number: pageResult.number,
      size: pageResult.size,
    );
  }
}
```

`PagedController.load` keeps the zero-based page, total elements and total
pages; when a deletion leaves the current page empty it steps back one page
so the screen never shows an empty page while records exist. `nextPage` and
`previousPage` guard against boundaries and loading. The list screens wrap the
content in `ListenableBuilder` and place the pager in `bottomNavigationBar`:

```dart
bottomNavigationBar: hasItems
    ? PaginationBar(
        page: _controller.page,
        pageCount: _controller.pageCount,
        totalElements: _controller.totalElements,
        enabled: !_controller.isLoading,
        onPrevious: _controller.previousPage,
        onNext: _controller.nextPage,
      )
    : null,
```

After a save, `loadPageOfUser` or `loadPageOfAddress` scans the pages from the
first and leaves the list on the page where the saved record appears. A
delete reloads the current page. `UserController.saveUser` sends `POST` for a
new record and `PUT` for an existing one; `AddressController.saveAddress`
does the same with the nested address routes and reloads the current page.

### Generated folders in the reference application

```
lib/fombok_generated/
  api/
    api__address_api.generated.dart
    api__user_api.generated.dart
  enums/
    models__currency.generated.dart
    models__document_type.generated.dart
    models__user_locale.generated.dart
    models__user_role.generated.dart
    models__user_status.generated.dart
  models/
    models__address.generated.dart
    models__address_request.generated.dart
    models__api_error.generated.dart
    models__calendar_date_patch.generated.dart
    models__calendar_test_fields.generated.dart
    models__document_number_fields.generated.dart
    models__page_result.generated.dart
    models__playground_fields.generated.dart
    models__user.generated.dart
    models__user_request.generated.dart
  validations/
    models__address.generated.dart
    models__address_request.generated.dart
    models__calendar_test_fields.generated.dart
    models__document_number_fields.generated.dart
    models__playground_fields.generated.dart
    models__user.generated.dart
    models__user_request.generated.dart
  fombok_chaining.dart
  fombok_registry.dart
```

`fombok_registry.dart` imports and re-exports the generated libraries and
exposes `fombokRegisterFieldDescriptors()`. The application imports the
registry once, never the individual generated files, and never edits generated
code by hand; every save on `dart run fombok start` recreates it.

## Data contract and scope

### Jackson and Spring Boot data format

Fombok speaks the data format of Jackson and Spring Boot while keeping the app
classes clean and idiomatic Dart: model classes stay plain Dart with
annotations only where a rule needs a binding. The contract covers:

- **JSON in camelCase** by default, matching Jackson's standard field naming,
  with `caseStyle` configurable per class (`camel`, `upperSnake`, `lowerSnake`
  or `asIs`) and per-field `override` wire names in `fombok.yaml`.
- **Enums in UPPER_SNAKE** on the wire, read case-insensitively with tolerant
  separators; `@FombokEnum` and the optional `fombokUnknown` member handle new
  values from the back end (closed fallback or open nullable decode).
- **Dates in ISO-8601**: `LocalDate` as `yyyy-MM-dd`
  (`FombokLocalDate`), `LocalDateTime` without timezone
  (`FombokLocalDateTime`), and `OffsetDateTime` with offset
  (`FombokOffsetDateTime`); values are never shifted by the device timezone
  unless `toDeviceDateTime()` is called explicitly.
- **Money and BigDecimal as plain decimal strings** such as `"1234.56"`
  (`FombokMoney` with scaled `BigInt` minor units), with no `double` anywhere
  in the decoding or encoding path.
- **Spring Data `Page` envelope**: `content`, `totalElements`, `totalPages`,
  `number`, `size` (pass-through `pageable` and `sort`) decoded as
  `FombokPage<T>` (alias `Page<T>`).
- **Back-end validation envelope per field**: `{code, message, errors:
  [{field, message}], correlationId}`; the application maps the `errors` to
  `FombokServerErrors` and the field annotation opts in through
  `messageBack: true` or `@MessageBack`, so each message appears under its
  field.
- **Generated HTTP client from `@FombokApi`** over the vendored Dio, with
  `GET`, `POST`, `PUT`, `DELETE`, `PATCH`, `QUERY`, `HEAD`, `OPTIONS`,
  `@Path`, `@Body`, `@Query`, `@Header` and the other exported HTTP
  annotations. `QUERY` (RFC 10008) is supported with the documented CORS
  requirement and POST fallback for 405/501.
- **Local validation mirrors Bean Validation**: `@NotNull`, `@Size`,
  `@Pattern`, and the type annotations for CPF, numeric and alphanumeric CNPJ,
  phone per locale with DDI/DDD/type, dates, money, postal codes per country,
  documents of six countries and email format.

### What Fombok does and does not do

Fombok covers mapping (JSON mappers, `copyWith`, equality), enum codecs,
validation with masks, placeholders and the graphic calendar, locale value
objects and validators, the `FombokApi` HTTP client over vendored Dio,
`FombokPage`, back-end error messages per field, Mix chaining when enabled,
and the CLI/watcher/build_runner toolchain with `fombok.yaml` and generated
folders.

Fombok is a library, not a framework. It does not provide state management,
route management, dependency injection, an application lifecycle or general UI
components beyond `FombokTextField` and its internal graphic calendar. The
visible label of a field is owned by the app; `FombokTextField` manages only
the field, its hint, its validation and the calendar dialog.

### Stacks and ecosystems

The design target is the Java and Kotlin ecosystem built on Jackson:
Spring Boot with Spring Web and Jackson (the primary design target), Quarkus,
Micronaut, Jakarta EE and JAX-RS, and Helidon, all using Jackson and JSON with
the same conventions.

Because Fombok works on the JSON contract, it also fits back ends in other
stacks that follow the same contract (camelCase JSON, enums as UPPER_SNAKE or
a configurable string, ISO-8601 dates, money as a decimal string, a per-field
validation error envelope, and a Spring-style or adjustable page envelope):
Node.js with Express, NestJS or Fastify, .NET and ASP.NET Core, Python with
FastAPI or Django REST Framework, Go with Gin, Echo or Fiber, Ruby on Rails,
PHP with Laravel, and Kotlin Ktor. Fombok has configuration for this
alignment: `caseStyle`, `serializers`, tolerant enum decoding with
`fombokUnknown` or the open `@FombokEnum` shape, `FombokPage`, and the
`FombokServerErrors` channel for per-field back-end messages. Fombok was
tested and approved on Spring Boot, Quarkus and Micronaut. When moving to a
non-Jackson stack, align the page envelope, date format, money as a decimal
string, enum wire names and per-field error envelope with the Fombok
configuration.

On the client, Fombok targets Flutter and Dart across Android, iOS, Web,
Windows, macOS and Linux. The HTTP annotations and client generator are
Fombok's own API surface, with vendored Dio used internally and credited in
NOTICE.

### Who it is for

Developers coming from Java and Spring Boot (Lombok, Jackson and Bean
Validation), Quarkus or Micronaut, and Flutter teams whose back end is Spring
Boot. It is also for any Dart or Flutter developer consuming a Spring/Jackson
API who wants less boilerplate, less handwritten code and a client that
respects the back-end contract. The short positioning is Lombok plus Jackson
for the Flutter side.

## CLI and watcher reference

### Watcher output

`fombok start` owns the watch lifecycle and never parses build_runner console
text (decisions 0076 and 0084). It polls the project signature, including the
discovery manifest and the source files, with a short debounce, then runs
`dart run build_runner build` once per save and drains and discards the child
output. Every build produces a short event:

- yellow `Generating...` when the build starts;
- green `Generated 3 files:` followed by the list of generated files (or
  `No files changed.` when nothing was written), derived from the exit code 0
  and the generated folder snapshot;
- red `Error in lib/models/user.dart:14: Expected an identifier.` when the
  saved file is incomplete, read from the structured builder diary
  `.dart_tool/fombok/build-diary.json` that the Fombok builders write on
  failure, with the file and line of the error and without the stack trace.
  Without a diary entry the line falls back to `Build failed.`. The watcher
  never exits on a failed build and the next save builds again.

The ANSI colours are emitted only when standard output is a real terminal with
ANSI support and `NO_COLOR` is absent or empty. Redirected output, tests and
other non TTY sinks receive plain text. Control C stops the watcher and its
child process. `fombok start -g` keeps its normal first generation pass output
and still uses the single-shot `build_runner build` command.

The watcher wrapper does not load the analyzer (decision 0083). The builders,
which already parse the sources inside `build_runner`, write the eligible file
paths to `.dart_tool/fombok/discovered.json`. `fombok start` reads that
manifest, applies the current `exclude` list and `classes` entries of
`fombok.yaml` and checks each path with a plain file stat. When the manifest
does not exist yet, as in the first `fombok start` of a project that has not
generated with this version, a light text scanner finds the models without the
analyzer; the next build writes the manifest.

The CLI asks for confirmation before changing a project where Fombok is absent
(or where the replaced libraries are present), and it runs `pub` and
`build_runner` with the Dart executable of the Flutter SDK that is running it,
never with a `dart` found on the PATH. The Flutter root from `FLUTTER_ROOT` or
`FLUTTER_HOME` is accepted only when it matches the SDK that owns the running
executable (decision 0081). File writes of the CLI, the editor visibility
settings and the config template resolve real paths and refuse symbolic links
or targets outside the project root. The first generation pass runs
`dart run build_runner build` without `--delete-conflicting-outputs`, so it
never deletes an existing `.dart` file (decision 0069).

### CLI reference

```sh
dart run fombok --help      # command list and options
dart run fombok --version   # version of this build
dart run fombok start -g    # install: warn, remove replaced packages, write
                            # fombok.yaml and run the first generation pass
dart run fombok start       # watch and regenerate on save (Control C ends it)
dart run fombok upgrade     # move the vendored libraries to the newest
                            # compatible version and report what changed
```

`fombok start -g` reads `pubspec.yaml`, warns about `dart_mappable`,
`retrofit` and `dio` (and their builders), asks for confirmation, removes
those packages and their generated artifacts and source references, adds
`fombok` and `build_runner`, writes `fombok.yaml`, `build.yaml` and the
`.dart_tool/fombok/` state, and runs the first build. `fombok start` requires
the install first, owns the watcher and prints the colored events described
above; it never stops on a failed build, and the next save builds again.
There is no stop command: Control C stops the watcher and its child process.
Exit codes are 0 on success, 64 on a bad command or option, 65 on a
configuration error, 66 on a missing project file and 70 on the version
floor; external tool failures propagate their own exit code.

## Annotations, two families

The configuration file remains the single authority for generation: an
annotation never authorises generation, so the rule is "zero annotation to
authorise generation". Automatic discovery of decision 0060 only makes the
default list of eligible models; exclusions and overrides still live in
`fombok.yaml`. Annotations on the model have a different job and come
in families that stay separate. A class that carries any field annotation
is marked with `@FombokModel()` (decision 0066); inside it the field annotations
use their short Bean Validation and type names, and an annotated class without
`@FombokModel()` stops the generation with a readable message. Enums carry
`@FombokEnum()` (decision 0065). Constructor annotations
(`@WithoutConstructor()`, `@CompulsoryConstructor()` and `@FullConstructor()`)
are described in [Constructor annotations](#constructor-annotations).

```dart
@FombokModel()
class CustomerForm {
  CustomerForm({
    required this.name,
    required this.code,
    required this.phone,
    this.cpf,
    this.cnpj,
    this.email,
    this.birthDate,
    this.amount,
    this.postalCode,
    this.ssn,
    this.ein,
    this.dni,
    this.nie,
    this.siren,
    this.siret,
    this.jpCorporateNumber,
    this.cnUnifiedSocialCreditCode,
  });

  @NotNull(message: 'Name is required')
  @Size(min: 2, max: 80)
  final String name;

  @Pattern(r'^[A-Z]{2}-\d{4}$', message: 'Invalid code')
  final String code;

  @Cpf(optional: true, message: 'Invalid CPF')
  final String? cpf;

  @Cnpj(optional: true)
  final String? cnpj;

  @Phone(locale: 'pt-BR', ddi: false, ddd: true, type: FombokPhoneType.mobile)
  final String phone;

  @Email(optional: true)
  final String? email;

  @Date(locale: 'pt-BR', optional: true)
  final FombokLocalDate? birthDate;

  @Money(currency: 'BRL', scale: 2, optional: true)
  final FombokMoney? amount;

  @PostalCode(locale: 'pt-BR', optional: true)
  final String? postalCode;

  @Ssn(optional: true)
  final String? ssn;

  @Ein(optional: true)
  final String? ein;

  @Dni(optional: true)
  final String? dni;

  @Nie(optional: true)
  final String? nie;

  @Siren(optional: true)
  final String? siren;

  @Siret(optional: true)
  final String? siret;

  @JpCorporateNumber(optional: true)
  final String? jpCorporateNumber;

  @CnUnifiedSocialCreditCode(optional: true)
  final String? cnUnifiedSocialCreditCode;
}
```

- **Type and mask binding**: `@Cpf`, `@Cnpj`, `@Phone`, `@PostalCode`,
  `@Money`, `@Date`, `@Email` and the document bindings `@Ssn`, `@Ein`,
  `@Dni`, `@Nie`, `@Siren`, `@Siret`, `@JpCorporateNumber` and
  `@CnUnifiedSocialCreditCode`. They say what the value is and bring the mask,
  the parser, the formatter and the check through the locale value objects
  (`FombokCpf`, `FombokCnpj`, `FombokMoney`, `FombokSsn`, `FombokEin`,
  `FombokDni`, `FombokNie`, `FombokSiren`, `FombokSiret`,
  `FombokJpCorporateNumber` and `FombokCnUnifiedSocialCreditCode`).
  `@Phone(locale: ..., localeField: ..., ddi: ..., ddd: ..., type: ...)` and
  `@PostalCode(locale: ...)` take the locale tag; `@Phone` also takes the
  country calling code (`ddi`, false by default), the area code (`ddd`, true
  by default) and the `FombokPhoneType` (`mobile` or `landline`, null accepts
  both) of decision 0078. `@Money(currency: ..., scale: ...)` takes the
  currency and scale and `@Date(locale: ..., pattern: ...)` takes the display
  locale (default `pt-BR`) and an optional explicit pattern. The wire value of a date is always ISO-8601
  (`yyyy-MM-dd`), whatever the locale; the mask is only the display format.
  `@Email` is the single email annotation: it validates the format with the
  global rule of decision 0032 and brings the field binding at the same time.
- **Constraints**: `@NotNull`, `@Size` and `@Pattern`, mirroring Bean
  Validation. They say what the value must satisfy. A custom `message` on a
  constraint replaces the violation code shown under the field. `@Pattern` is
  checked synchronously on the UI isolate: the text is limited to 256
  characters and the generator rejects a nested quantifier (a repeated group
  repeated again, such as `^(\w+)+$`) and an ambiguous repetition (a
  quantified group containing alternation or an optional item, such as
  `^(a|aa)+$`, `^(?:a|ab)*$`, `(a?)+` or `(?:a?){2,}`), which can freeze the
  frame with a hostile input. The runtime pattern cache applies the same
  rejection as defense in depth (decisions 0069 and 0081).

The back end and the database remain the source of truth for validation. The
model annotations and the form validator mirror the rule on the client, they
never replace the server check.

The short field annotations and the Fombok class annotations are the Fombok
owned surface. The Fombok HTTP annotations and types exported by the package
(`@FombokApi`, `@GET`, `@POST`, `@PUT`, `@DELETE`, `@PATCH`, `@QUERY`, `@HEAD`,
`@Path`, `@Body`, `@Query`, `@Header`, `@Headers`, `@Field`, `@Part`,
`@PartMap`, `@FormUrlEncoded`, `@MultiPart`, `@NoBody`, `@BodyExtra`,
`@CacheControl`, `Parser`, `HttpMethod`, `Method`, `OPTIONS`,
`PreventNullToAbsent` and `Queries`) keep their names as the fork contract of
decision 0011, and the vendored Mix surface of `package:fombok/ui.dart` keeps
its vendored names. Decision 0066 records the naming rule.

### Constructor annotations

Fombok generates model constructors in the Lombok style, with one annotation
per constructor kind on top of the class, next to `@FombokModel()`:

```dart
@FombokModel()
@FullConstructor()
class UserRequest {
  final String name;

  @FieldDefault(UserLocale.ptBr)
  final UserLocale locale;

  final String? cpf;
}
```

- `@WithoutConstructor()` generates an unnamed constructor with no
  parameters. Every final nullable field without an initializer is initialized
  to `null`, and a field with a declaration initializer or `@FieldDefault(...)`
  keeps its value. A non-nullable field without a default value stops the sync
  with a readable error naming the file, the class and the field.
- `@CompulsoryConstructor()` generates an unnamed constructor with named
  parameters only for the required fields. A required field is a public
  instance field that is not nullable, has no declaration initializer and no
  `@FieldDefault(...)`: it becomes `required this.name`. The other fields keep
  their declaration initializer, receive their `@FieldDefault(...)` value or
  are initialized to `null` when nullable.
- `@FullConstructor()` generates an unnamed constructor with one named
  parameter per public instance field: `required this.name` for a non-nullable
  field without a default value, `this.cpf` for a nullable field, and
  `this.locale = UserLocale.ptBr` for a field carrying
  `@FieldDefault(...)`. A field with a declaration initializer keeps that
  value and is not a parameter. A private field and a `late` field are not
  parameters either; a private field that needs a value accepts
  `@FieldDefault(...)` or must be nullable.
- `@FieldDefault(expr)` is the field annotation that supplies the constant
  expression used as the default value of the generated parameter or
  initializer, for example `@FieldDefault(UserLocale.ptBr)`,
  `@FieldDefault('pt-BR')` or `@FieldDefault(0)`. It cannot be combined with a
  field initializer, a `late` field or a field declaration with more than one
  variable.
- Every constructor annotation accepts `isConst: false` to force a non-const
  constructor. By default the generated constructor is `const` when every
  instance field is final and not late. A `const` constructor also requires
  constant default expressions and a `const` superclass constructor.

Before, the model carried the constructor by hand:

```dart
@FombokModel()
class UserRequest {
  final String name;
  final UserLocale locale;
  final String? cpf;

  const UserRequest({
    required this.name,
    this.locale = UserLocale.ptBr,
    this.cpf,
  });
}
```

After, the model declares only the annotation and the fields; the Fombok CLI
syncs the constructor:

```dart
@FombokModel()
@FullConstructor()
class UserRequest {
  final String name;

  @FieldDefault(UserLocale.ptBr)
  final UserLocale locale;

  final String? cpf;

  const UserRequest({
    required this.name,
    this.locale = UserLocale.ptBr,
    this.cpf,
  });
}
```

The constructor lives in the class itself, as a normal member placed after the
last declared field and before methods, getters and other constructors, with a
blank line around it and no marker comment. Dart does not allow a generated
library to add a constructor to an existing class, so the synchronization is
performed by the CLI before every `build_runner` pass: `fombok start -g` runs it
before the first generation pass and `fombok start` runs it before each watched
build. Ownership of the generated constructor is stored outside the model, in
`.dart_tool/fombok/constructors.json`, which records the source hash, the
annotation, the field signature, the span and the constructor text. The model
source stays clean. After changing a constructor annotation or a field, run
`fombok start -g` or keep `fombok start` running; a bare
`dart run build_runner build` only regenerates the mappers and libraries under
`lib/fombok_generated/`.

The sync rules are:

- It is idempotent: when the annotation, the fields and the generated
  constructor text did not change, the model file is not rewritten.
- When a field, annotation or `isConst` changes, the owned constructor is
  replaced and the file is formatted deterministically with `dart_style`.
- When the annotation is removed, the owned constructor and its surrounding
  blank line are removed.
- Without a previous ownership record, a class that already declares an
  unnamed constructor identical to the desired one is adopted silently, with
  no file rewrite. A different unnamed constructor stops the sync with a
  readable conflict error.
- When a generated constructor is edited by hand it becomes a manual
  constructor: the next sync stops with a conflict error naming the file, the
  class and how to resolve it, or keeps it as manual when the annotation was
  removed.
- More than one constructor annotation on the same class is an error because
  Dart allows only one unnamed constructor per class. A constructor annotation
  on a class without `@FombokModel()` is also an error.

### Dynamic locale and currency fields (decision 0072)

A rule can follow another field of the same model at runtime instead of a fixed
annotation value:

```dart
@Phone(localeField: 'locale')
final String phone;

@PostalCode(localeField: 'locale')
final String cep;

@Date(localeField: 'locale')
final FombokLocalDate birthDate;

@Money(currencyField: 'currency')
final FombokMoney? income;
```

`localeField` is accepted by `@Phone`, `@PostalCode` and `@Date`; it names a
public non-static field of the same model holding the locale tag. `currencyField`
is accepted by `@Money` and names the field holding the ISO 4217 code; the
scale comes from the currency metadata (JPY 0, the others 2). `@Date` cannot
combine `localeField` with an explicit `pattern`, and a missing or empty field
reference stops the generation.

The screen publishes the current values with the pure Dart store
`FombokModelValues.set(modelKey, field, value)` (exported by
`package:fombok/fombok.dart` and `package:fombok/ui.dart`). The descriptor
exposes `resolvedLocaleTag`, `resolvedDatePattern`, `resolvedCurrency` and
`resolvedScale`, and its `formatInput`, `parse`, `format`, `validate` and
`resolvedPlaceholder` follow the stored value; when the store is empty the
annotation default (`pt-BR`, `dd/MM/yyyy`, `BRL`, annotation scale) is used.
`FombokTextField` rebuilds when a stored value changes, so the mask, the rule
and the hint follow the selected locale or currency without a manual descriptor.

When a field opts into server messages (`messageBack: true` or `@MessageBack`)
and has no local `message`, a local violation shows the readable default of the
violation (for example `Invalid email address`) instead of the raw code such as
`email.invalid`. The application can still provide its own localized `message`.

### Date mask by locale

`@Date(locale: ...)` derives the display mask from the locale when
`pattern` is omitted; an explicit `pattern` overrides it. The six masks are
the same patterns of the locale value objects (decisions 0030 and 0063):

| Locale | Default `@Date` mask | Example (`2026-12-31`) |
| --- | --- | --- |
| `pt-BR` | `dd/MM/yyyy` | `31/12/2026` |
| `en` | `MM/dd/yyyy` | `12/31/2026` |
| `es` | `dd/MM/yyyy` | `31/12/2026` |
| `fr` | `dd/MM/yyyy` | `31/12/2026` |
| `ja` | `yyyy/MM/dd` | `2026/12/31` |
| `zh` | `yyyy-MM-dd` | `2026-12-31` |

The wire format stays `yyyy-MM-dd` (ISO-8601) in every locale: the mask and
the display formatter never change the JSON contract.

### Graphic calendar (decisions 0085 and 0091)

The graphic calendar is a behavior of `FombokTextField`, configured on the
widget call (decision 0091). The `@Date` annotation keeps only the date rule
(`locale`, `pattern`, `localeField`, `message`, `messageBack`, `optional`).
No new public widget is added.

```dart
@Date(localeField: 'locale', optional: true)
final FombokLocalDate? calendarDate;

FombokTextField(
  modelKey: 'UserForm',
  field: 'calendarDate',
  graphicCalendar: true,
  calendarLocale: 'zh-chinese',
  calendarBackgroundColor: 0xFFF7F2E8,
  calendarArrowColor: 0xFF4E1020,
  calendarFontColor: 0xFF231318,
  calendarFontFamily: 'DejaVu Serif',
  calendarMarkStyle: FombokCalendarMarkStyle.sharp,
  calendarIcon: true,
  calendarIconColor: 0xFFD9A83F,
  databaseType: 'mysql',
)
```

- `graphicCalendar` (`bool`, false by default, widget parameter): false keeps
  the masked typing and the locale pattern. True makes the field read-only;
  tapping it opens the internal calendar dialog. The arrows change month, the
  month title expands the 12 month grid and the year title expands the year
  grid (arrows change year and page of 12 years). Selecting a day closes the
  dialog, writes the ISO `yyyy-MM-dd` wire value and displays the date in the
  locale pattern. Optional fields expose a clear action in the field and in
  the dialog. Invalid calendar values throw a readable `ArgumentError` when
  the widget builds.
- `calendarLocale` (`String?`): `pt-BR`, `en`, `es`, `fr`, `ja`, `zh`
  (Gregorian with Chinese labels), `zh-chinese` and its alias `zh-lunar`
  (Chinese lunisolar cells and heading through the internal conversion module
  in `lib/src/date/fombok_chinese_lunar.dart`). When omitted, the calendar
  follows the resolved locale of the field (`localeField` or `locale`); when
  informed it wins for the calendar.
- `calendarBackgroundColor`, `calendarArrowColor`, `calendarFontColor`
  (`int?`, ARGB `0xAARRGGBB`): the UI converts with
  `Color(value & 0xFFFFFFFF)`. Null uses the Fombok default palette:
  background `#F7F2E8`, arrows `#4E1020`, font `#231318`. Out-of-range values
  throw an [ArgumentError].
- `calendarFontFamily` (`String?`): optional font family name applied to
  every calendar text (month/year header, weekday names, days, months, years,
  lunar label and Clear). It changes the typeface only; font sizes stay the
  same. Null keeps the default theme font, and glyphs the family does not
  cover use the platform font fallback. An empty value throws an
  [ArgumentError] (decision 0087).
- `calendarMarkStyle` (`FombokCalendarMarkStyle?`): visual language of the
  navigation arrows and of the contour of the selected day, month and year.
  `ring` is the default when omitted (ring with two thin chevrons inside;
  selected day is a thin ring and selected month/year a thin rounded
  rectangle). `double` draws two chevrons with double concentric contours;
  `bold` draws a thick chevron with a thick contour; `sharp` draws a filled
  triangle with diamond contours around the day and the month/year text. No
  style fills the selected cell or changes the background; colors follow
  `calendarArrowColor`. The previous and next arrows are exact horizontal
  mirrors (also swapped in RTL), and the tooltip, focus, actions, limits and
  the configured colors stay the same (decisions 0088 and 0089).
- `calendarIcon` (`bool`, false by default): whether the field draws
  Fombok's internal calendar icon (`Icons.calendar_today_outlined`). When
  false the field draws no calendar icon and the app places its own icon
  outside the field; the field remains read-only, tapping it opens the
  calendar dialog, and the optional clear action stays in the field. When
  true the internal icon is drawn and the clear action continues. This only
  changes the icon (decision 0090).
- `calendarIconColor` (`int?`, ARGB `0xAARRGGBB`): color of the internal
  calendar icon drawing only when `calendarIcon` is true; null keeps the
  default theme icon color and the field background never changes. It
  requires `calendarIcon: true`: a constructor assertion and the runtime
  validation throw a readable error when the color is given without the
  internal icon; likewise an out-of-range ARGB value is rejected (decision
  0090).
- `databaseType` (`String?`, case-insensitive; validated by the widget):
  `dart` (default when omitted), `postgres`, `mysql`, `mariadb`, `sqlserver`
  and `oracle`. The calendar navigation range follows the database and the
  selectable dates follow the four-digit ISO wire. An unknown value throws an
  `ArgumentError`; the widget also reports `date.range` outside the range:

| `databaseType` | Real range | Year navigation | Selectable ISO |
| --- | --- | --- | --- |
| omitted / `dart` | -271821-04-20 .. 275760-09-13 | -271821 .. 275760 | 0001 .. 9999 |
| `postgres` | 4713 BC .. 5874897 AD | -4712 .. 5874897 | 0001 .. 9999 |
| `mysql` | 1000-01-01 .. 9999-12-31 | 1000 .. 9999 | 1000 .. 9999 |
| `mariadb` | 1000-01-01 .. 9999-12-31 | 1000 .. 9999 | 1000 .. 9999 |
| `sqlserver` | 0001-01-01 .. 9999-12-31 | 1 .. 9999 | 0001 .. 9999 |
| `oracle` | 4712 BC .. 9999-12-31 | -4712 .. 9999 | 0001 .. 9999 |

The core exports `FombokDatabaseType`, `FombokDateRange`,
`FombokCalendarMarkStyle` and `fombokDateRangeFor`; the widget takes the
calendar parameters directly while the descriptor keeps only the date rule
fields (`resolvedLocaleTag`, `datePattern` and the formatter/validator). Dates
outside the selectable range report `date.range` (rendered as `Invalid date`
by the default message table). The Chinese lunar conversion module covers 1900
through 2100 and is credited in NOTICE; dates outside that range fall back to
the Gregorian labels of `zh`. The calendar follows the ambient `Directionality`
for RTL and exposes readable `Semantics` labels on the day, month, year and
arrow cells. Keyboard support: focus starts inside the dialog, Tab visits
Previous/Next, month, year, day cells and Clear, Enter/Space activates the
focused control, Escape or the barrier closes the dialog on every platform
including Web (even when Web accessibility semantics holds DOM focus). A
single Escape closes only the calendar dialog, once, in normal and semantics
modes, returning the focus to the date field and keeping the screen below
open. The Next arrow stops at the maximum selectable month and the Previous
arrow stops at the minimum selectable month, matching the year grid page
bounds. The selected day, month and year are marked by the contour of the
chosen mark style only, with no translucent fill, and the day, month and year
cells have no focus or hover state overlay (no grey tint). The month and year
header buttons also have no grey focus/hover state overlay and no extra focus
indicator; the only visual selection mark is the selected-cell contour. The
Previous and Next arrow buttons have no grey focus, hover or splash overlay
either, keeping the same tooltip, accessible name, Tab, Enter/Space and
actions.

## FombokTextField

`FombokTextField` takes the model name and the field name and resolves the
generated field descriptor (`Model.field`) from the generated `validations/`
map. The public surface carries no descriptor and no locale: the mask, the
parser, the output formatter, the locale and the validation message all come
from the field annotation of the model (decisions 0035, 0066 and 0067).

```dart
Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    const Text('Phone'),
    FombokTextField(
      modelKey: 'UserRequest',
      field: 'phone',
      controller: _phoneController,
      validateKey: FombokValidateKey.submit,
      typeError: FombokTypeError.invalid,
    ),
  ],
)
```

- `modelKey` and `field`: names of the `@FombokModel` class and of the
  annotated field. Together they form the key `Model.field` of the generated
  descriptor map. When the descriptor is not found the widget throws a
  readable `FombokFieldDescriptorNotFoundException` naming the model and the
  field and explaining how to register the generated descriptors.
- `validateKey`: when the validation error fires. Values are `submit` (the
  default, validates on form submit), `blur` (validates when the field loses
  focus) and `typing` (validates while typing, once the field was edited).
  The Flutter `autovalidateMode` is not part of the call.
- `typeError`: category of the error the field reports. Values are `required`
  (only the missing value rule), `invalid` (the default, missing value plus
  type rule and constraints) and `server` (no local validation, the server
  owns the check). The message never comes from this enum: it comes from the
  field annotation of the model (the binding message or the constraint
  message).
- `placeholder`: optional hint shown inside the empty field through
  an `ExcludeSemantics` hint widget (decision 0082), so the placeholder is
  visible but never becomes the accessible name of the input. The caller
  associates the visible label with `Semantics(label: ...)` around the field.
  When omitted the field uses the default placeholder of the descriptor type
  and locale (decision 0070). When informed
  it wins over the default. The hint is the only decoration text the widget
  manages: it has no built-in label. The caller owns the label with a normal
  Flutter widget (a `Text` above the field, a `ListTile`, a custom layout or
  any other choice), which keeps the label free to follow the application
  style (decision 0070). Wrap the field in `Semantics(label: ...)` with the
  visible label so the input accessible name is that label and never the
  placeholder (decision 0082); the hint is rendered through an
  `ExcludeSemantics` widget for the same reason.
- `controller`, `initialValue`, `enabled`, `onChanged` and `onSaved` keep
  their usual roles. When the widget owns the controller it shows
  `initialValue` formatted with the descriptor; an external controller keeps
  its own text.
- When the field scrolls out of a lazy list such as `ListView`, it stays alive
  (decision 0077), so the text, the internal controller and the validation
  state survive the recycling of the item. A local error already shown on
  screen is revalidated on every edit and disappears once the value is
  corrected, whatever the `validateKey` mode is (submit, blur or typing).

### Complete `FombokTextField` parameter list

Every constructor parameter of the widget today:

| Parameter | Type / default | Purpose |
| --- | --- | --- |
| `key` | `Key?` | Optional widget key. |
| `modelKey` | `String`, required | Model name used with `field` as the descriptor key `Model.field`. |
| `field` | `String`, required | Field name whose generated descriptor drives mask, parser, formatter, validation and hint. |
| `controller` | `TextEditingController?` | External text controller; when omitted the widget owns one. |
| `initialValue` | `Object?` | Initial value formatted with the descriptor when the widget owns the controller. |
| `enabled` | `bool`, default `true` | Disables editing and actions when false. |
| `validateKey` | `FombokValidateKey`, default `submit` | When the error appears: `submit`, `blur` or `typing`. |
| `typeError` | `FombokTypeError`, default `invalid` | Error category: `required`, `invalid` or `server`. |
| `placeholder` | `String?` | Overrides the default hint; rendered inside `ExcludeSemantics`, never as the accessible name. |
| `graphicCalendar` | `bool`, default `false` | Opens the internal graphic calendar dialog instead of masked typing. |
| `calendarLocale` | `String?` | Calendar display locale; falls back to the field locale when null. |
| `calendarBackgroundColor` | `int?`, `0xAARRGGBB` | Calendar background; null uses the Fombok default palette. |
| `calendarArrowColor` | `int?`, `0xAARRGGBB` | Arrow and selected-contour color; null uses the default palette. |
| `calendarFontColor` | `int?`, `0xAARRGGBB` | Calendar text color; null uses the default palette. |
| `calendarFontFamily` | `String?` | Font family of every calendar text; sizes stay unchanged. |
| `databaseType` | `String?` | `dart`, `postgres`, `mysql`, `mariadb`, `sqlserver` or `oracle`; limits and `date.range`. |
| `calendarMarkStyle` | `FombokCalendarMarkStyle?` | `ring` (default), `double`, `bold` or `sharp`; matches arrow and selected contour. |
| `calendarIcon` | `bool`, default `false` | True draws Fombok's internal calendar icon; false leaves the icon to the app outside the field. |
| `calendarIconColor` | `int?`, `0xAARRGGBB` | Color of the internal icon stroke; requires `calendarIcon: true`; never changes the field background. |
| `onChanged` | `ValueChanged<FombokFieldValue>?` | Receives a `FombokFieldValue` snapshot on every edit. |
| `onSaved` | `FormFieldSetter<String>?` | Receives the masked text when the enclosing form saves. |

There is no `label` parameter (decision 0070): the caller owns the label as
any normal Flutter widget and, when needed, associates it with
`Semantics(label: ...)`; the placeholder is only a hint.

`FombokFieldValue` carries the current snapshot:

```dart
FombokTextField(
  modelKey: 'UserRequest',
  field: 'cpf',
  validateKey: FombokValidateKey.typing,
  onChanged: (FombokFieldValue value) {
    final shown = value.text;             // masked text
    final wire = value.parsed;            // canonical value or null
    final problems = value.violations;    // violation codes, empty when valid
    final ok = value.isValid;             // problems.isEmpty
  },
  onSaved: (String raw) {
    // raw is the masked text; parse with the descriptor when needed
  },
)
```

```dart
// FombokFieldValue API
class FombokFieldValue {
  final String text;            // masked text shown in the field
  final String? parsed;         // canonical wire value, null while incomplete
  final List<String> violations; // type and constraint violation codes
  bool get isValid;             // violations.isEmpty
}
```

The generated `fombok_registry.dart` exports
`fombokRegisterFieldDescriptors()`. Call it once at startup (or in the test
setup), or initialize the generated mappers, so the descriptors are registered
before the first field builds. The widget resolves the descriptor from the
runtime registry of `FombokFieldDescriptorRegistry`.

### Validation messages: local, messageBack and @MessageBack (decision 0068)

Fombok offers three ways to define the message a field shows:

1. **Local message**: `@Email(message: 'Invalid email')`,
   `@NotNull(message: 'Email is required')` and the other annotations with
   `message`. The text is rendered locally as quick feedback while the user
   types or submits. It is the default behavior and needs no channel.
2. **`messageBack: true`**: `@Email(messageBack: true)` or
   `@NotNull(messageBack: true)` replaces the local message of that annotation
   by the message the back end returns for the field. `message` and
   `messageBack: true` are mutually exclusive: the generator stops with a
   readable error naming the file, the class, the field and the annotation
   when both appear together. `messageBack` is `false` by default.
3. **`@MessageBack`**: a field annotation, alone or together with a type
   annotation, that captures every back-end validation message of the
   attribute, including rules Fombok does not know (a custom back-end rule or
   a standard Bean Validation message such as `must not be null`). It keeps
   the local annotation messages and lets the back-end message take over when
   it arrives.

Without `messageBack: true` and without `@MessageBack`, a back-end message is
not shown by `FombokTextField` (nothing changes from before). A field that
declares one of the two accepts the server message even when its local
`typeError` is `required` or `invalid`; `typeError: FombokTypeError.server`
also disables the local validation and displays the server message.

The application delivers the back-end `errors[]` list once through the
channel, indexed by `Model.field`:

```dart
final error = ApiException.from(thrown);
FombokServerErrors.setFrom('UserRequest', error.errorsByField);
```

```dart
@FombokModel()
class UserRequest {
  UserRequest({required this.email, required this.birthDate});

  @NotNull(message: 'Email is required')
  @Email(messageBack: true)
  final String email;

  @NotNull(message: 'Birth date is required')
  @Date(pattern: 'dd/MM/yyyy', message: 'Invalid date')
  @MessageBack()
  final FombokLocalDate birthDate;
}
```

`FombokTextField` reads `FombokServerErrors.messageFor(modelKey, field)`,
shows the message below the field and clears that field when the user edits
it (`FombokServerErrors.clearField` is called by the widget). `FombokServerErrors.setMessages`
accepts more than one message for the same field and `clearModel` clears one
model. A field name must be plain (no dot): a dotted key is ignored so one
model can never overwrite the message of another model (decision 0069). The channel is pure Dart and is exported by `package:fombok/fombok.dart`
and `package:fombok/ui.dart`.

The server error channel is process wide. The application must clear it at
session and screen boundaries: call `FombokServerErrors.clear()` on logout, on
an account or tenant change, and call `FombokServerErrors.clearModel(modelKey)`
when a form or screen opens or closes and before a new request (decisions 0068
and 0081). This keeps a message from one session or form from appearing in
another.


### Money mask and caret (decision 0073)

The money input fills the digits from the right and ignores leading padding
zeros, so only significant digits are counted and formatted (`150050` becomes
`1.500,50`, JPY `000123456` becomes `123,456`). While typing, the caret keeps
the same number of digits to its right, which keeps it at the end and never
moves it into the padding zero of `0,01` (decision 0073).

### Placeholders by type and locale (decision 0070)

The generated descriptor carries the placeholder of the type and locale
(`FombokFieldDescriptor.placeholder`), and `FombokFieldDescriptor.resolvedPlaceholder`
derives the same default when a manually built descriptor omits it. The
widget passes it as an `ExcludeSemantics` hint widget, so a screen needs no
manual placeholder and the hint never becomes the accessible name of the input. The override is the optional `placeholder` parameter of
`FombokTextField`; `FombokTextField(..., placeholder: 'CPF do titular')` wins
over the default.

| Type | Condition | Placeholder |
| --- | --- | --- |
| `cpf` | all locales | `000.000.000-00` |
| `cnpj` | numeric and 2026 alphanumeric mask | `AA.AAA.AAA/AAAA-00` |
| `phone` | `pt-BR` default/mobile | `(00) 00000-0000` |
| `phone` | `pt-BR` landline | `(00) 0000-0000` |
| `phone` | `en` (both types) | `(000) 000-0000` |
| `phone` | `es` (both types) | `000 00 00 00` |
| `phone` | `fr` (both types) | `00 00 00 00 00` |
| `phone` | `ja` mobile | `000-0000-0000` |
| `phone` | `ja` landline | `00-0000-0000` |
| `phone` | `zh` (both types) | `000 0000 0000` |
| `postalCode` | `pt-BR` | `00000-000` |
| `postalCode` | `en` | `00000` |
| `postalCode` | `es` | `00000` |
| `postalCode` | `fr` | `00000` |
| `postalCode` | `ja` | `000-0000` |
| `postalCode` | `zh` | `000000` |
| `date` | `dd/MM/yyyy` | `dd/MM/yyyy` |
| `date` | `MM/dd/yyyy` | `MM/dd/yyyy` |
| `date` | `yyyy/MM/dd` | `yyyy/MM/dd` |
| `date` | `yyyy-MM-dd` | `yyyy-MM-dd` |
| `date` | any custom pattern with `yyyy`, `MM` and `dd` | the pattern letters as typed |
| `money` | `BRL`, scale 2 | `0,00` |
| `money` | `USD`, scale 2 | `0.00` |
| `money` | `EUR`, scale 2 | `0,00` |
| `money` | `JPY`, scale 0 | `0` |
| `money` | other currency or scale | zero with the currency decimal separator and the scale digits |
| `email` | all locales | `fombok@email.com` |
| `ssn` | all locales | `000-00-0000` |
| `ein` | all locales | `00-0000000` |
| `dni` | all locales | `00000000-A` |
| `nie` | all locales | `X0000000-A` |
| `siren` | all locales | `000 000 000` |
| `siret` | all locales | `000 000 000 00000` |
| `jpCorporateNumber` | all locales | `0000000000000` |
| `cnUnifiedSocialCreditCode` | all locales | `000000000000000000` |
| `text` | all locales | no default placeholder |

`@Phone` options (decision 0078): `ddi: true` prefixes `+` plus as many zeros
as the country calling code has digits (`+0` for the United States, `+00` for
Brazil, Spain, France, Japan and China), and a country calling code typed or
pasted next to the mask prefix is normalized so it is not duplicated (decision
0082); `ddd: false` removes the area code
group (`00000-0000` for a Brazilian mobile, `0000-0000` for a Brazilian
landline, `000-0000` for the United States); `type: FombokPhoneType.mobile` or
`FombokPhoneType.landline` selects the type format and validation while null
accepts both. The validation and the mask follow the same options, including a
`phone.mobile` or `phone.landline` violation when the number belongs to the
other type. The sample numbers and the country code lengths come from the
vendored libphonenumber metadata (`metadata_by_iso_code.dart`,
`metadata_examples_by_iso_code.dart` and `metadata_formats_by_iso_code.dart`).

```dart
Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    const Text('Phone'),
    FombokTextField(
      modelKey: 'UserRequest',
      field: 'phone',
      // No placeholder needed: the generated descriptor carries the locale hint.
    ),
  ],
)
```

## Models and generated requirements

A mapped class must expose a public constructor and public fields (decision
0019); private-only construction or no public field is a generation error
naming the class. A public constructor can be declared by hand or generated by
`@WithoutConstructor()`, `@CompulsoryConstructor()` or `@FullConstructor()`
through the constructor sync of the CLI (see Constructor annotations). A class with annotated fields must also carry `@FombokModel()`
(decision 0066). Enums have two shapes (decisions 0041 and 0065): with the
`fombokUnknown` member the closed codec falls back to that member, preserves the
raw string for the round trip and handles it in the generated `when`; without
the member, which requires `@FombokEnum()`, the open codec decodes an unknown
value to null, keeps the raw string for the nullable `when` arm
`fombokUnknown(String? raw)`, and a non nullable field raises a readable
`FombokUnknownEnumValueException` naming the enum and the raw value. An enum
without the member and without `@FombokEnum()` is a generation error. The
generated API client has
a constructor that creates the vendored Dio internally (`baseUrl` and optional
`dio` named arguments), so a consumer never imports a vendor path. The Fombok HTTP
annotations (`@FombokApi`, `@GET`, `@POST`, `@QUERY`, `@Path`, `@Body`, `@Query`,
`@Header` and the other HTTP annotations) are exported from
`package:fombok/fombok.dart`, and Dio itself is never exported.

### Enums, models and JSON mapping

```dart
import 'package:fombok/fombok.dart';

@FombokEnum()
enum PaymentStatus { pendingPayment, paid, failed, fombokUnknown }

@FombokEnum()
enum DeliveryMethod { pickup, express, standard }

@FombokModel()
class Order {
  Order({
    required this.id,
    required this.status,
    this.delivery,
    this.total,
    this.createdAt,
    this.contactEmail,
  });

  @NotNull()
  @Size(min: 1, max: 40)
  final String id;

  final PaymentStatus status;
  final DeliveryMethod? delivery;

  @Money()
  final FombokMoney? total;

  @Date(optional: true)
  final FombokLocalDate? createdAt;

  @Email(optional: true)
  final String? contactEmail;
}
```

Generated code for this model and its enums:

```dart
final order = OrderMapper.fromJson(jsonString);       // static mapper
final map = order.toMap();                            // Map<String, dynamic>
final json = order.toJson();                          // JSON string
final copy = order.copyWith(status: PaymentStatus.paid);

final label = order.status.when(
  pendingPayment: () => 'Pending',
  paid: () => 'Paid',
  failed: () => 'Falhou',
  fombokUnknown: (raw) => 'Unknown: $raw',
);
```

- `PaymentStatus` declares `fombokUnknown`: the closed codec maps unknown
  wire values to that member and preserves the raw string for `when`.
- `DeliveryMethod` has no `fombokUnknown` and carries `@FombokEnum()`: the
  open codec returns null for an unknown value (use a nullable field), keeps
  the raw string for the `when` arm `fombokUnknown(String? raw)`, and throws
  `FombokUnknownEnumValueException` for a non nullable field.
- `fromMap`, `fromJson`, `toMap`, `toJson` and `copyWith` are generated by
  `dart run fombok start` or `dart run build_runner build`; `fombok.yaml`
  controls field casing (`camel` default, `upperSnake`, `lowerSnake`, `asIs`)
  and wire-name overrides.

### HTTP client with @FombokApi

```dart
import 'package:fombok/fombok.dart';

@FombokApi(baseUrl: 'https://api.example.com/')
abstract class OrderApi {
  @GET('/orders/{id}')
  Future<Order> getOrder(@Path('id') int id);

  @GET('/orders')
  Future<FombokPage<Order>> listOrders(
    @Query('page') int page,
    @Query('size') int size,
  );

  @POST('/orders')
  Future<Order> createOrder(@Body() OrderRequest body);

  @PUT('/orders/{id}')
  Future<Order> updateOrder(@Path('id') int id, @Body() OrderRequest body);

  @PATCH('/orders/{id}')
  Future<Order> patchOrder(
    @Path('id') int id,
    @Body() Map<String, dynamic> changes,
  );

  @DELETE('/orders/{id}')
  Future<void> deleteOrder(
    @Path('id') int id,
    @Header('X-Reason') String reason,
  );

  @HEAD('/orders/{id}')
  Future<void> orderExists(@Path('id') int id);

  @QUERY('/orders/search')
  Future<List<Order>> searchOrders(
    @Body() Map<String, dynamic> filter,
    @Query('role') String role,
    @Header('X-Trace') String trace,
  );

  @POST('/profile')
  @FormUrlEncoded()
  Future<void> updateProfile(@Field('name') String name);

  @POST('/upload')
  @MultiPart()
  Future<void> upload(@Part(name: 'title') String title);
}
```

Generated client and use:

```dart
final api = OrderApiFombokClient(baseUrl: 'https://api.example.com/');
final page = await api.listOrders(0, 20);
final orders = page.data;
final order = await api.getOrder(42);
```

- The generator emits `OrderApiFombokClient` in
  `lib/fombok_generated/api/` with a constructor that creates the vendored Dio
  internally (`baseUrl` and optional `dio` named arguments); the consumer
  never imports a vendor path and Dio is not exported by Fombok.
- HTTP methods: `@GET`, `@POST`, `@PUT`, `@PATCH`, `@DELETE`, `@HEAD`,
  `@OPTIONS` and `@QUERY` (RFC 10008).
- Parameters and options: `@Path`, `@Query`, `@Queries`, `@Body` (with
  `nullToAbsent`), `@BodyExtra`, `@NoBody`, `@Header`, `@Headers`, `@Field`
  with `@FormUrlEncoded`, `@Part` and `@PartMap` with `@MultiPart`,
  `@CacheControl`, `@PreventNullToAbsent`, `Parser` (choose the response
  parser), `HttpMethod` and `Method`.
- `@FombokApi` accepts `baseUrl`, global `headers` and `parser`; `Headers`
  override per method. Base URLs should end in `/` when paths are relative.
- `generate.client: false` turns the client generator off and writes no
  `@FombokApi` implementation; the mapper, enum codecs and value objects keep
  working (decision 0052).

### HTTP QUERY (RFC 10008)

A method annotated `@QUERY('/path')` generates a call through the vendored
Dio `query` API (Dio 5.11.1 has `query` and `queryUri`), keeping `@Body`,
`@Query` and `@Header` and the same response and error contract as the other
methods. On Flutter Web the browser fetch sends `QUERY` in uppercase, and the
server must allow `QUERY` in `Access-Control-Allow-Methods` during CORS
preflight. When a server or proxy answers 405 or 501 to `QUERY`, the API
should keep a POST fallback endpoint; the generated client does not change
the HTTP method silently.

## Jackson contract

Fombok targets Jackson based back ends and names the three stacks covered by
default. The rules are the same for all of them because all three serialise
with Jackson by default:

| Contract | Jackson rule (Spring Boot, Quarkus, Micronaut and other Jackson back ends) | Fombok behaviour |
| --- | --- | --- |
| Enum | Constant name on the wire, for example `PENDING_PAYMENT` | Writes UPPER_SNAKE, reads case-insensitively; with `fombokUnknown` maps an unknown value to the member preserving the raw string, and under `@FombokEnum()` without the member decodes it to null (readable error in a non nullable field) |
| Field casing | camelCase Java fields, snake_case usually configured per project | `caseStyle` per class: `camel` (default), `upperSnake`, `lowerSnake`, `asIs`; `override` map for a class field or an enum member, the `@JsonProperty` escape hatch |
| FombokMoney | `BigDecimal` as a plain decimal string, for example `"1234.56"` | Converted to `FombokMoney` with scaled integer units (`BigInt`) plus the currency code; no `double` anywhere in the path |
| Date | `LocalDateTime` without timezone, `LocalDate` date only, `OffsetDateTime` with offset | Read as component-only `FombokLocalDateTime` or `FombokLocalDate`, never shifted by the device timezone; an offset preserves its offset in ISO-8601 |
| Pagination | Spring Data `Page`: `content`, `totalElements`, `totalPages`, `number`, `size` | Generated `Page<T>` (alias `FombokPage<T>`) with a `data` getter returning `List<T>` and `total`; `pageable` and `sort` are ignored pass-through fields |

## Languages and locales

Fombok works with a closed set of six locales. A locale selects the language
and country rules for masks, placeholders, calendar labels, phone metadata,
postal codes, documents, default currency and date patterns. The calendar also
accepts the Chinese lunar variants `zh-chinese` and its alias `zh-lunar`.

| Locale | Country | Date mask and placeholder | Phone | Postal code | Documents | Default currency |
| --- | --- | --- | --- | --- | --- | --- |
| `pt-BR` | Brazil | `dd/MM/yyyy`; placeholder `dd/MM/yyyy` | `+55`, DDD area code, mobile/landline types, formats and lengths from the Brazil metadata (`(00) 00000-0000` mobile, `(00) 0000-0000` landline) | CEP `00000-000` with Correios range and mask | CPF; CNPJ numeric and 2026 alphanumeric (`AA.AAA.AAA/AAAA-00`) | BRL (`R$`, scale 2, `1.234,56`) |
| `en` | United States | `MM/dd/yyyy`; placeholder `MM/dd/yyyy` | `+1`, NANP area code, mobile/landline types, formats and lengths from the US metadata (`(000) 000-0000`) | US ZIP `00000` and ZIP+4 `00000-0000`; the `en` postal rule also accepts UK postcodes | SSN; EIN | USD (`$`, scale 2, `1,234.56`) |
| `es` | Spain | `dd/MM/yyyy`; placeholder `dd/MM/yyyy` | `+34`, Spanish formats and lengths from the Spain metadata (`000 00 00 00`) | `00000`, province 01 to 52 | DNI; NIE | EUR (`€`, scale 2, `1.234,56 €`) |
| `fr` | France | `dd/MM/yyyy`; placeholder `dd/MM/yyyy` | `+33`, French formats and lengths from the France metadata (`00 00 00 00 00`) | `00000`, departments 01 to 95 and overseas codes 971 to 978, 980, 986, 987 and 988 | SIREN; SIRET | EUR (`€`, scale 2, `1 234,56 €`) |
| `ja` | Japan | `yyyy/MM/dd`; placeholder `yyyy/MM/dd` | `+81`, Japanese formats and lengths from the Japan metadata (`000-0000-0000` mobile, `00-0000-0000` landline) | `000-0000` | Corporate number (13 digits) | JPY (`¥`, scale 0, `1,234`) |
| `zh` | China | `yyyy-MM-dd`; placeholder `yyyy-MM-dd` | `+86`, Chinese formats and lengths from the China metadata (`000 0000 0000`) | `000000`, first digit 1 to 8 | Unified social credit code (18 characters) | CNY (`¥`, scale 2, `1,234.56`) |

- **Calendar labels and lunar variant:** every locale has its month names,
  weekday names and date labels used by the calendar dialog. `zh` shows the
  Gregorian calendar with Chinese labels; `zh-chinese` and `zh-lunar` show the
  Chinese lunisolar cells and heading through the internal conversion module,
  covered for 1900 to 2100 and falling back to the Gregorian `zh` labels
  outside that range.
- **Calendar locale:** `FombokTextField.calendarLocale` accepts the six
  locales plus `zh-chinese` and `zh-lunar`; when omitted it follows the
  resolved locale of the field (`localeField` or `locale`).
- **Dynamic locale:** annotations accept `locale` and `localeField`, and
  `FombokModelValues.set(modelKey, field, value)` updates the resolved tag at
  runtime; `FombokTextField` rebuilds its mask, rules and hint when the value
  changes. `@Money(currencyField: ...)` follows an ISO 4217 field of the same
  model in the same way.
- **Validation and messages:** `@Phone`, `@PostalCode` and the document
  bindings apply the rules of their country; local validation mirrors Bean
  Validation and the field type annotations. Each locale carries its currency
  metadata (`FombokCurrencyInfo`) for formatting, parsing and the typing mask.
  Error text is provided by the app through `message`, by the back end through
  `messageBack`/`@MessageBack` and `FombokServerErrors`, or by the readable
  English default messages of the library; the app is responsible for
  localized wording.
- **Phone options:** `@Phone` and `FombokPhoneNumber` take `locale` or
  `localeField`, `ddi` (country calling code prefix), `ddd` (area code, DDD in
  Brazil) and `type` (`FombokPhoneType.mobile` or `landline`); the formats and
  valid lengths per country come from the vendored libphonenumber metadata
  pruned to these six regions.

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

### Documents (CPF, CNPJ and international documents)

Every document validator shares the same static surface: `tryParse` returns the
value object or null, `isValid` checks the text, `format` formats a valid
value and `mask` formats the partial input while the user types.

```dart
final cpf = FombokCpf.tryParse('529.982.247-25'); // FombokCpf? or null
final cpfOk = FombokCpf.isValid('529.982.247-25');
final cpfText = FombokCpf.format('52998224725');  // 529.982.247-25
final cpfMask = FombokCpf.mask('5299822');        // progressive mask

final cnpj = FombokCnpj.tryParse('12.ABC.345/01DE-35'); // numeric or 2026 alphanumeric
final cnpjOk = FombokCnpj.isValid('12.ABC.345/01DE-35');
```

The same API exists on `FombokSsn`, `FombokEin`, `FombokDni`, `FombokNie`,
`FombokSiren`, `FombokSiret`, `FombokJpCorporateNumber` and
`FombokCnUnifiedSocialCreditCode`. `FombokDocuments.forLocale(FombokLocale.ptBr)`
returns the document rules of a locale (person and company rules, mask,
pattern and official source), and `FombokDocumentRule` is the metadata shape.

### Postal codes

```dart
final ok = FombokPostalCodeValue.isValid('01001-000', FombokLocale.ptBr);
final formatted = FombokPostalCodeValue.format('01001000', FombokLocale.ptBr);
final partial = FombokPostalCodeValue.mask('01001', FombokLocale.ptBr);
final source = FombokPostalCodeValue.sourceFor(FombokLocale.ptBr);
```

The rules per locale are in the table above; `en` accepts US ZIP/ZIP+4 and
United Kingdom postcodes, `es` validates province 01 to 52, `fr` validates
departments 01 to 95 and the overseas codes, `ja` uses `NNN-NNNN` and `zh`
uses six digits starting with 1 to 8.

### Dates and times

```dart
final date = FombokLocalDate.parse('2026-12-31');
final iso = date.toIso8601String();          // 2026-12-31
final local = FombokLocalDateTime.parse('2026-12-31T23:59:59');
final withOffset = FombokOffsetDateTime.parse('2026-12-31T23:59:59-03:00');
final explicitDevice = date.toDeviceDateTime(); // opt in only
```

`FombokLocalDate`, `FombokLocalDateTime` and `FombokOffsetDateTime` never
consult the device timezone implicitly; `toDeviceDateTime()` is the explicit
conversion. The wire values are ISO-8601, and `@Date` only chooses the screen
mask and locale; the graphic calendar lives on `FombokTextField` (decision
0091).

### Money

```dart
final amount = FombokMoney.parse('1234.56', currency: 'BRL');
final cash = FombokMoney.fromUnits(BigInt.from(123456), currency: 'BRL', scale: 2);
final zero = FombokMoney.zero(currency: 'JPY', scale: 0);
final wire = amount.toWireString();          // 1234.56
final sum = amount + cash;                   // scaled BigInt arithmetic
final diff = amount - cash;
final formatted = FombokLocale.ptBr.currency.format(BigInt.from(123456));
// R$ 1.234,56
final parsedUi = FombokLocale.ptBr.currency.parse('1.234,56'); // BigInt? 123456
```

`FombokMoney` stores `minorUnits` as `BigInt` plus `scale` and `currency`; it
never passes through a `double`. Parse a plain decimal wire string, format it
with the `FombokLocale` currency metadata, or let `@Money` bind it to a
`FombokTextField`.

### Page

```dart
final page = FombokPage.fromSpringMap(
  springPageMap,
  (item) => UserMapper.fromMap(item as Map<String, dynamic>),
);
final items = page.data;        // List<User>
final total = page.total;       // totalElements
final current = page.number;     // zero-based page index
final pages = page.totalPages;
final first = page.isFirst;
final last = page.isLast;
final count = page.itemCount;
```

`FombokPage<T>` (also exported as `Page<T>`) reads Spring Data `content`,
`totalElements`, `totalPages`, `number`, `size` and ignores `pageable` and
`sort` as pass-through fields. `FombokPage.fromJson` and
`FombokPage.fromSpringJson` are the JSON entrypoints used by generated
clients.

### Locale defaults and currency metadata

```dart
final locale = FombokLocale.ptBr;
final tag = locale.tag;                     // pt-BR
final country = locale.countryCode;        // BR
final pattern = locale.datePattern;        // dd/MM/yyyy
final currency = locale.currency;          // FombokCurrencyInfo
final code = currency.code;                // BRL
final symbol = currency.symbol;            // R$
final value = currency.format(BigInt.from(123456)); // R$ 1.234,56
final parsed = currency.parse('1.234,56'); // BigInt? 123456
final mask = currency.mask('123456');      // 1.234,56
```

`FombokLocale` is the closed enum of the six locales; `FombokLocale.tryParse`
accepts tags such as `pt`, `pt-BR`, `en-US`, `zh-Hans` and returns null outside
the six.

### Privacy note on personal and company documents (LGPD and GDPR)

The document validators cover CPF, CNPJ, SSN, EIN, DNI, NIE, SIREN, SIRET,
Japanese corporate number and Chinese unified social credit code. Most of them
confirm structure only (check digits, allowed prefixes and lengths); they
cannot confirm that the document was issued or belongs to a person. Collect
these identifiers only when a legal or business requirement demands it, under
a valid legal basis, protect them as personal or sensitive data, do not log
them, limit retention and access, and follow the privacy law that applies to
your users (for example LGPD in Brazil or GDPR in the European Union). A
company document can also identify an individual (sole proprietor, partner or
signatory), so handle it with the same care. Fombok validates locally and makes
no network calls by itself; only the generated HTTP client talks to the back
end you configure. `FombokServerErrors` and `FombokModelValues` live in memory
for the process lifetime, so clear them at session and screen boundaries as
described in the validation section.

## Isolated and advanced usage

The core entrypoint is pure Dart and imports no Flutter library:

```dart
import 'package:fombok/fombok.dart';
import 'package:my_app/fombok_generated/models/models__order.generated.dart';
import 'package:my_app/fombok_generated/enums/models__order.generated.dart';

final order = OrderMapper.fromJson(payload);
final status = PaymentStatus.fromWire(payload['status']);
```

Use `generate.mix: false` when the project wants only the data layer and no
generated chaining; use `generate.client: false` when the project wants only
the mapper, codecs, descriptors and value objects and keeps its own HTTP
client. The generated category files under `lib/fombok_generated/` are
independent libraries; the registry is the convenience import point. The
public boundary is enforced by `test/platform/entrypoint_boundary_test.dart`:
`package:fombok/fombok.dart` never reaches a Flutter library and
`package:fombok/ui.dart` never re-exports the pure core entrypoint.

For a field outside the generated map, the public descriptor types are
exported by `package:fombok/fombok.dart` and `package:fombok/ui.dart`:

```dart
final descriptor = FombokFieldDescriptor(
  className: 'ManualForm',
  fieldName: 'phone',
  type: FombokFieldType.phone,
  optional: false,
  inputFormatter: FombokPhoneRule.formatInput,
  parser: FombokPhoneRule.parse,
  outputFormatter: FombokPhoneRule.formatOutput,
  validator: FombokPhoneRule.validate,
);
FombokFieldDescriptorRegistry.register(descriptor);
```

`FombokFieldDescriptorRegistry.register` and `registerAll` feed the same
registry used by generated descriptors, and `FombokFieldDescriptor.resolve`
throws a readable `FombokFieldDescriptorNotFoundException` when a key is
missing.

## Mix and the generated chaining

Mix is the single styling system of the package (decision 0027) and it is opt
in: import `package:fombok/ui.dart` for Mix and the input widget, and turn
`generate.mix` on in `fombok.yaml` for the generated chaining helpers. With the
switch on, the build writes `fombok_chaining.dart` into the generated folder
and the generated registry exports it; with the switch off, no chaining library
is generated at all. `ui.dart` carries no second static chaining extension, so
a project that imports both the UI entrypoint and its generated registry never
sees an ambiguous extension member.

```dart
import 'package:fombok/ui.dart';
import 'package:my_app/fombok_generated/fombok_registry.dart';

Widget card = Text('Order ready')
    .padding(16)
    .center()
    .backgroundColor(const Color(0xFFF7F2E8))
    .borderRadius(12);
```

The generated extension provides `padding`, `paddingHorizontal`,
`paddingVertical`, `margin`, `marginHorizontal`, `marginVertical`, `center`,
`alignment`, `backgroundColor`, `width`, `height`, `size` and
`borderRadius`, each backed by Mix. The UI layer shortens the time to build
the interface; it does not make the application run faster or shorten the
frame time (decision 0026).

`center()` fills the parent when the constraints are tight and shrinks to its
child when they are loose, so `padding(16).center().backgroundColor(...)` paints
a card sized to its content, never the whole layout, and it stays safe inside a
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
`lib/`, organized by category (decision 0067):

```
lib/fombok_generated/
  models/          mappers and data of the models
  enums/           enum codecs
  validations/     field descriptors and their maps
  api/             generated @FombokApi client implementations
  translations/    global back-end message translation map (translations: true)
  fombok_chaining.dart   generated Mix chaining helpers (generate.mix on)
  fombok_registry.dart   root registry: exports everything and registers descriptors
```

The file names stay derived from the source path (`lib/models/user.dart`
becomes `models__user.generated.dart`), so two files with the same name in
different folders never collide. The handwritten `lib/api/` of the consumer
project is untouched: the generated client implementations live in
`lib/fombok_generated/api/`. `fombok_registry.dart` imports the generated
validation maps, reexports every generated library and exposes
`fombokRegisterFieldDescriptors()`.

Every generated file carries a header stating that it is generated, the
command that regenerates it and the warning that manual edits are lost on the
next run. The application imports only `lib/fombok_generated/fombok_registry.dart`.

The folder is hidden at the editor level only, by `files.exclude` in
`.vscode/settings.json` and the excluded folder entry in `.idea/`. The switch
`generated_files_visible` controls only those editor entries, never
generation: `false` (the default) writes the exclusion, and `true` removes it
to reveal the folder. `fombok start -g` and `fombok start` apply the switch
idempotently, preserving every other editor setting, comment and file. The
generated folder is restricted to `[A-Za-z0-9_./-]` by the config parser and
its value is XML escaped before entering the `.idea` files (decision 0069).
Hiding is cosmetic and per machine: it does not stop `dart format`,
`dart analyze`, search or Go to File from reaching the files. A project without VS Code or
Android Studio simply sees a normal folder and loses nothing. Deleting the
folder by accident is recovered by running `dart run build_runner build`
again.

## Removal: the replaced packages cannot coexist

`dart_mappable`, `retrofit` and `dio` cannot stay in a project that uses
Fombok: Fombok ships its own copies of all three, and keeping the originals
means two runtimes, two generations over the same files and two Dio types.
Their builders `dart_mappable_builder` and `retrofit_generator` are removed
from `dev_dependencies` too (decision 0060); `build_runner` stays, because
Fombok uses it. On `fombok start -g`, the CLI warns in English, lists the
project files that import the packages about to be removed, and asks for
confirmation. Confirmed, it removes each one that exists and adds `fombok`,
deletes the generated artifacts left by the replaced libraries under `lib/`
(`*.mapper.dart`, `*.freezed.dart` and the `*.g.dart` of retrofit and
json_serializable), keeping `lib/fombok_generated` and the `.g.dart` of other
generators, and cleans the `part` and `part of` directives that pointed to
them; it also cleans the sources under `lib/` (decision 0061): removes the
`package:dart_mappable` imports, the `@MappableClass`, `@MappableEnum` and
`@MappableValue` annotations and the `with XMappable` mixins (keeping other
mixins), replaces the `package:retrofit` import with
`package:fombok/fombok.dart` and removes the `parser: Parser.DartMappable`
argument of `@FombokApi`. Files that still import `package:dio` are not
rewritten automatically: they are listed at the end as manual migration
needed, because Fombok does not export Dio. The CLI reports the cleaned
files, what changed in each, and the manual list; refused, it aborts and
leaves the project byte for byte untouched. A third
party package that depends on `dio` cannot be satisfied by removal alone;
that corner is documented and measured separately.

### Two supported Dio modes

Decision 0052 fixes two modes and no hybrid:

- **Fombok client on** (`generate.client: true`, the default): the project has
  no public `dio` dependency and uses the generated client, which constructs
  the vendored Dio internally. Interceptors and adapters from the public `dio`
  ecosystem do not apply to this mode.
- **Keep your own dio** (`generate.client: false`): the client generator is
  off and writes no `@FombokApi` implementation; the project keeps its own `dio`
  and still uses the mapper, the enum codec, the Spring helpers and the value
  objects. There is no half state with both a public `dio` and an active Fombok
  client generator.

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
example/verbosity/fombok/user.dart   total  44  code  30  comment 5  blank  9

Code lines: 72 fewer with Fombok (71% reduction).
```

Re-run the script after any change to verify the numbers instead of trusting
this copy.

## Example project

`example/` is a small cross-platform Flutter application that depends on the
package by path, generates its own code from its own `fombok.yaml` and
exercises a generated model, an enum with `fombokUnknown` and `when`, the
generated API client and the field descriptors:

```sh
cd example
flutter pub get
dart run build_runner build
flutter run
```

Build the three verified targets from `example/`:

```sh
flutter build apk
flutter build web --release --no-tree-shake-icons --wasm
flutter build linux
```

## In production at Spartanus Gestão Inteligente

Fombok is adopted in production by **Spartanus Gestão Inteligente** in two systems:

- **Company** (`company_front`): the institutional front end built with Flutter Web,
  consuming the Company Spring Boot API. It publishes products, headlines and vacancies, runs
  the lead and contact capture form in four languages (pt-BR, en, es and zh-Hans), and uses
  generated API clients, `FombokTextField`, validators, masks, generated constructors and
  back-end message translations.
- **Vision** (`vision`): the Instituição management platform. The dashboard web covers leads,
  sales, clients and installations, products and plans, vacancies and candidates, headlines,
  users and roles, reports and the permission matrix; the app covers Android and iOS with
  six-digit e-mail binding, device biometrics, dashboard, leads, sales, clients and
  installations, reports and profile. It uses Fombok across both surfaces.

Fombok is tested and approved on all supported platforms: Android, iOS, Web, Linux, macOS and
Windows.

## When to use, migration and rollback

- Use Fombok when you want one annotated data layer for a Jackson back end and a Flutter app,
  with generated clients, validators, masks, constructors and back-end message translations.
- The installer removes `dart_mappable`, `retrofit` and `dio` because Fombok vendors their
  runtime; to keep your own Dio in a production project, set `generate.client: false`
  (the "keep your own Dio" mode) and keep your current HTTP layer.
- Migration is annotation-driven and was exercised on the real Company front end; removal is
  manual: restore your previous libraries, remove the Fombok annotations and generated folder,
  and point your imports back to the previous libraries.

## Public test repositories

The library is exercised first in two public test applications:

- [`usertest-back-end`](https://github.com/spartanus-gestao-inteligente/usertest-back-end):
  Spring Boot back end with a user and address CRUD.
- [`usertest_front`](https://github.com/spartanus-gestao-inteligente/usertest_front):
  Flutter reference client consuming that API.

Use them as a reference, apply Fombok to your own project or download them to
study the integration. The interface of `usertest_front` is in Portuguese by
choice of its developer; anyone can change the interface in any way they
want.

## Resource measurements, estimates and verified platforms

The library was applied and validated in a test system consisting of a Spring
Boot backend with PostgreSQL and a Flutter application consuming the API. The
exercised flows covered models and mapping, validations and masks,
placeholders, phone with DDI, DDD and type, documents, dates and the graphic
calendar, money, postal code, the `@FombokApi` client, `FombokPage`,
back-end validation messages per field, and the watcher and CLI. Results:
unit and widget tests, Chrome tests, validation on Android, iOS, Web, Windows,
macOS and Linux, plus the development tooling measurements on Linux, macOS and
Windows.

### Measured resource use of the watcher and generator

These are measurements, not estimates. They measure the development machine
tooling: the watcher and generator run on the developer's desktop machine and
do not run on a phone or tablet. They were taken on 2026-12-31 with a test
application (a Spring Boot backend with PostgreSQL and a Flutter app consuming
the API), running the `dart run fombok start` watcher with the wrapper that
reads the discovery manifest and runs one single-shot
`dart run build_runner build` per save (decisions 0083 and 0084). Machines:
Linux with 8 cores and 31.4 GB RAM; macOS with 8 vCPU and
16 GiB RAM; Windows 11 with 4 vCPU and 8 GB RAM.

**Important:** the `build_runner` numbers are a transient peak during the
build, not resident memory. On Windows the wrapper appears as two Dart
processes (`dart.exe` 47.6 MB + the second Dart process 59.8 MB = ~107.4 MB), against
about 48 to 50 MB on Linux and macOS.

| Metric (development tooling, test application) | Linux | macOS | Windows 11 |
| --- | --- | --- | --- |
| Wrapper RSS at rest | ~49.7 MB (peak 50-60 MB) | ~48.0 MB (peak 49.8-60.4 MB) | ~107.4 MB (2 processes: `dart.exe` 47.6 + second Dart process 59.8 MB; peak 109.3 MB) |
| `build_runner` RSS during a save | 241-268 MB (initial peak 269 MB) | 249-272 MB (initial peak 218 MB) | 312-326 MB |
| Total watcher at rest / peak during save | 49.7 / 295-320 MB | 48 / 299-332 MB | 107.4 / 421-435 MB |
| CPU at rest | 0.60% | 1.17% | 1.56% |
| Time per save | 1.5-2.1 s (average 1.9 s) | 3.06-3.70 s (average 3.5 s) | 2.87-4.30 s (average 3.5 s) |
| CPU time per save | ~1.33-1.35 CPU-s (85-89% of one core) | 2.5-2.85 CPU-s (76-82% of one core) | 2.58-3.53 CPU-s (73.5-96.6% of one core) |
| First generation (existing cache) | 2.69 s | 4.09 s | 40.93 s (first read on this machine; warm cache returns to a few seconds) |
| Test application project size on disk | 2.6 GB | 708 MB | 254 MB |
| `lib/fombok_generated` size | 208 KB | 188 KB | 146 KB |
| `.dart_tool/build` size | 17 MB | 18 MB | 16.9 MB |
| Free disk | ~436 GB | ~29 GiB of 80 GiB | ~59.6 GB |
| Total / free memory | 31.4 GB / ~24.4 GB | 16 GiB / ~5.8 GiB | 8 GB / 4 GB |

Why these numbers look this way: the watcher wrapper fell from ~137 MB to
48-50 MB because the builder writes the discovery manifest and the wrapper no
longer loads the analyzer. `build_runner` is single-shot per save, so its
memory is a transient peak, not a resident cost. Windows shows the highest
values because of the working set and DLLs of the two processes, a new process
per save, antivirus scanning files and the smaller 4 vCPU / 8 GB Windows machine.

### Code and effort estimate

This table is an **estimate**, not a measurement, except for the Fombok line
that is measured on the current test application. It compares the same set of
features and behavior.

| Scenario (test application) | Handwritten lines | Generated lines | Total |
| --- | --- | --- | --- |
| With Fombok (measured) | 4,640 | 6,030 | ~10,670 |
| Pure Flutter without libraries | ~8,000-10,000 | none, all manual | ~8,000-10,000 handwritten |
| Retrofit + dio + json_serializable only | ~7,500-9,000 | ~3,500-4,500 | ~11,000-13,500 |

Fombok reduces handwritten code by about 40-50%.

| Effort estimate (test application, same feature parity) | With Fombok | Without Fombok | Estimated saving |
| --- | --- | --- | --- |
| Experienced human Flutter developer | 40-70 hours | 90-150 hours | 50-80 hours (~40-55%) |

The human estimate is an estimate, not a timed measurement: an experienced
Flutter developer would build the test application with Fombok in about 40 to
70 hours, and without Fombok (writing or adapting validation, masks, locale
formats, dates, money, phone and documents, per-field back-end errors,
tolerant enums and the HTTP client) in about 90 to 150 hours. The estimated
saving is 50 to 80 hours, about 40 to 55% of manual effort, and grows in
systems with more models and screens. The assumptions are parity of features
and behavior, and that Fombok concentrates in the runtime and generator the
validation, masks, locales, dates, money, documents, tolerant enums,
`FombokPage` and back-end messages per field. The library has about 19,858 own
lines (handwritten code plus the generated chaining) and 53,693 vendored
lines; the handwritten app code is the part that costs to maintain.

### Verified platforms

Fombok is pure Dart and Flutter and is verified on all six Flutter platforms:
Android, iOS, Web, Windows, macOS and Linux. The calendar and fields are pure
Flutter widgets with no native code, so the same behavior applies on every
platform. The vendored Dio keeps its platform imports behind conditional
imports, so the web build compiles with no IO code in the bundle.

| Platform | Verified scope | Status |
| --- | --- | --- |
| Android | Screen, calendar and generation on Android | Verified |
| iOS | Flutter and Dart runtime and widgets, no native code | Verified |
| Web | Screen, calendar and generation in Chrome | Verified |
| Windows | Generation in Windows Terminal, screen through the web build in Edge, and resource measurement on the Windows 11 | Verified |
| macOS | Generation and resource measurement; Flutter and Dart runtime on the macOS | Verified |
| Linux | Screen, calendar, generation and resource measurement on Linux desktop | Verified |

## Complete library: corrections and maintenance only

Fombok 1.0.0 is complete and maintained. Contributions are welcome for
corrections and maintenance, not for new features.

What it does today:

- Model mappers generated for every eligible class under `lib/`: `fromMap`
  and `fromJson`, `toMap` and `toJson`, `copyWith`, and the field metadata,
  with per class field casing and `override` wire names.
- Enum codecs generated for public enums, including enum only files:
  UPPER_SNAKE wire values, tolerant read, the closed `fombokUnknown` fallback
  or the open `@FombokEnum()` null shape, `when` with the unknown arm, and
  `fromWire`/`toWire`.
- HTTP client generated from `@FombokApi` for `GET`, `POST`, `PUT`, `DELETE`,
  `PATCH`, `HEAD`, `OPTIONS` and `QUERY` (RFC 10008), with `@Path`, `@Query`,
  `@Queries`, `@Body`, `@Header`, `@Headers`, form and multipart parameters,
  body mapping, response mapping and error handling through the vendored Dio
  and the Fombok HTTP client, and with `generate.client` to turn the generator off.
- Field descriptors generated from the type, mask and constraint annotations
  (`@Cpf`, `@Cnpj`, `@Phone`, `@PostalCode`, `@Money`, `@Date`, `@Email`, the
  document bindings, `@NotNull`, `@Size`, `@Pattern`) inside a `@FombokModel`
  class, consumed by `FombokTextField(modelKey: ..., field: ...)`, which
  resolves the generated descriptor with the mask, parser, output formatter,
  locale, validator and the default placeholder of the type and locale;
  `FombokTextField(..., placeholder: ...)` can override the hint. `validateKey` selects the trigger (`submit`, `blur`,
  `typing`) and `typeError` selects the error category (`required`, `invalid`,
  `server`); messages come from the model annotation. Back-end messages are
  shown through `messageBack: true` or `@MessageBack` and the
  `FombokServerErrors` channel, which clears the field when the user edits it
  (decision 0068).
- Generated code organized by category under `lib/fombok_generated/`:
  `models/`, `enums/`, `validations/` and `api/`, with the root
  `fombok_registry.dart` reexporting everything and exposing
  `fombokRegisterFieldDescriptors()` (decision 0067).
- Mix with generated `FombokWidgetChaining` helpers when `generate.mix` is
  true.
- Value objects and validators for the six locales (`pt-BR`, `en`, `es`, `fr`,
  `ja`, `zh`): documents (CPF, CNPJ numeric and 2026 alphanumeric, SSN, EIN,
  DNI, NIE, SIREN, SIRET, Japanese corporate number, Chinese unified social
  credit code), postal codes with masks, phones with AsYouType, email format,
  currency formatting and parsing, and the locale date patterns.
- `FombokMoney` with scaled `BigInt` units and no `double`; timezone-free dates
  (`FombokLocalDate`, `FombokLocalDateTime`, `FombokOffsetDateTime`); and the
  Spring `Page` envelope (`FombokPage<T>`, alias `Page<T>`).
- CLI: `dart run fombok start -g` (asks for confirmation, then installs,
  replaces and removes the three libraries and their builders, cleans
  generated files, part directives and source references, writes
  `fombok.yaml`, `build.yaml` and `build_runner`, and runs the first
  generation pass), `dart run fombok start` (watch and regenerate on save) and
  `dart run fombok upgrade`. The CLI uses the Dart executable of the running
  Flutter SDK, not the PATH dart, and never passes
  `--delete-conflicting-outputs` (decision 0069).
- Configuration in `fombok.yaml`: automatic discovery of eligible models,
  public enum files and `@FombokApi` clients, `exclude`, per file `classes`
  overrides (`caseStyle`, `override`, `serializers`), `generate.folder`,
  `generate.mix`, `generate.client`, `generate.translations` and
  `generated_files_visible`.
- Generated code in `lib/fombok_generated/`, organized in category subfolders
  with one root registry (`fombok_registry.dart`) and editor hiding in VS Code
  and Android Studio.
- Effective Flutter and Dart version floor enforced at runtime, with
  resolution on the ten stable releases before the floor.

## Support

For support, contact fombok@spartanus.com.br to open a ticket, request support
or send questions. Maintenance is provided by Spartanus Gestão Inteligente.
New versions and updates will be released.

## Author

Fombok is designed and maintained by Leandro Batista Dias, Product Engineer at
Spartanus Gestão Inteligente.

## Credits

Fombok is built on top of dart_mappable, dart_mappable_builder, retrofit,
retrofit_generator, dio and dio_web_adapter (MIT), Mix and mix_annotations
(BSD 3-Clause, opt in through `package:fombok/ui.dart`), and
phone_numbers_parser (MIT) with Google libphonenumber metadata (Apache License
2.0), pruned to six regions. The vendored copies keep their original licence
files, and the changes made to each one are declared in the [NOTICE](NOTICE)
file, with the Apache 2.0 change declaration for the libphonenumber metadata.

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

The generated code under `lib/fombok_generated` is not committed (decisions
0039 and 0067), so a fresh clone generates it before running the suite:

    flutter pub get
    dart run build_runner build
    flutter analyze
    flutter test

The CI workflow in `.github/workflows/ci.yaml` runs the same steps, with the
actions pinned by commit SHA, `permissions: contents: read` and an
OSV-Scanner step that scans `pubspec.lock` (decision 0069). `flutter
test` is the test command for the whole suite, the UI suites under `test/ui`
included, because the Flutter SDK pins `test_api` 0.7.12 and every test imports
`package:flutter_test`. `CONTRIBUTING.md` lists the build and test commands and
`ARCHITECTURE.md` describes the vendored folders and the generated output.
