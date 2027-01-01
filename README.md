# Fombok

One package for the Flutter data layer, in the spirit of **Lombok** for Java and
targeting the **Jackson** contract that Spring Boot, Quarkus and Micronaut
developers already use: annotations, mapper, Fombok HTTP client and Dio in one
place, vendored together and driven by one configuration file, `fombok.yaml`.

Fombok is a library, not a framework. It offers three independent, removable
capabilities: the data layer, Mix with generated chaining (opt in), and value
objects by locale. Nothing here controls the application lifecycle, the file
structure or the state management.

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
configuration error. `generate.mix` switches the chaining generator and
`generate.client` switches the API client generator. The old `yes` key is
still accepted for compatibility and ignored.

## Annotations, two families

The configuration file remains the single authority for generation: an
annotation never authorises generation, so the rule is "zero annotation to
authorise generation". Automatic discovery of decision 0060 only makes the
default list of eligible models; exclusions and overrides still live in
`fombok.yaml`. Annotations on the model have a different job and come
in two families that stay separate. A class that carries any field annotation
is marked with `@FombokModel()` (decision 0066); inside it the field annotations
use their short Bean Validation and type names, and an annotated class without
`@FombokModel()` stops the generation with a readable message. Enums carry
`@FombokEnum()` (decision 0065).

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
    const Text('Telefone'),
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

The generated `fombok_registry.dart` exports
`fombokRegisterFieldDescriptors()`. Call it once at startup (or in the test
setup), or initialize the generated mappers, so the descriptors are registered
before the first field builds. The widget resolves the descriptor from the
runtime registry of `FombokFieldDescriptorRegistry`.

### Validation messages: local, messageBack and @MessageBack (decision 0068)

Fombok offers three ways to define the message a field shows:

1. **Local message**: `@Email(message: 'E-mail inválido')`,
   `@NotNull(message: 'Informe o e-mail')` and the other annotations with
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
  @NotNull(message: 'Informe o e-mail')
  @Email(messageBack: true)
  final String email;

  @NotNull(message: 'Informe a data de nascimento')
  @Date(pattern: 'dd/MM/yyyy', message: 'Data inválida')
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
    const Text('Telefone'),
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
naming the class. A class with annotated fields must also carry `@FombokModel()`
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

| Contract | Jackson rule (Spring Boot, Quarkus, Micronaut) | Fombok behaviour |
| --- | --- | --- |
| Enum | Constant name on the wire, for example `PENDING_PAYMENT` | Writes UPPER_SNAKE, reads case-insensitively; with `fombokUnknown` maps an unknown value to the member preserving the raw string, and under `@FombokEnum()` without the member decodes it to null (readable error in a non nullable field) |
| Field casing | camelCase Java fields, snake_case usually configured per project | `caseStyle` per class: `camel` (default), `upperSnake`, `lowerSnake`, `asIs`; `override` map for a class field or an enum member, the `@JsonProperty` escape hatch |
| FombokMoney | `BigDecimal` as a plain decimal string, for example `"1234.56"` | Converted to `FombokMoney` with scaled integer units (`BigInt`) plus the currency code; no `double` anywhere in the path |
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

### Privacy note on personal and company documents

The document validators cover CPF, CNPJ, SSN, EIN, DNI, NIE, SIREN, SIRET,
Japanese corporate number and Chinese unified social credit code. Most of them
confirm structure only (check digits, allowed prefixes and lengths); they
cannot confirm that the document was issued or belongs to a person. Collect
these identifiers only when a legal or business requirement demands it, under
a valid legal basis, protect them as personal or sensitive data, do not log
them, limit retention and access, and follow the privacy law that applies to
your users (for example LGPD in Brazil or GDPR in the European Union). A
company document can also identify an individual (sole proprietor, partner or
signatory), so handle it with the same care.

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

The UI layer shortens the time to build the interface; it does not make the
application run faster or shorten the frame time (decision 0026).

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

### Verified platforms

Verified by building the example from the same code: **Android**, **web** and
**Linux desktop**. Not verified yet and therefore not claimed: **iOS**,
**Windows** and **macOS**. The vendored Dio keeps its platform imports behind
conditional imports, so the web build compiles with no IO code in the bundle.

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
  `generate.mix`, `generate.client` and `generated_files_visible`.
- Generated code in `lib/fombok_generated/`, organized in category subfolders
  with one root registry (`fombok_registry.dart`) and editor hiding in VS Code
  and Android Studio.
- Effective Flutter and Dart version floor enforced at runtime, with
  resolution on the ten stable releases before the floor.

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
