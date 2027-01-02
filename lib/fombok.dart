/// Fombok core entrypoint: pure Dart, no Flutter import (decision 0055).
///
/// Fombok is a library, not a framework (decision 0031): the data layer, the
/// type and mask annotations, the constraint annotations, the enum codec
/// runtime, the money, date and page types and the locale value objects live
/// here, behind this entrypoint. The Flutter surface lives in
/// `package:fombok/ui.dart`.
library;

import 'src/page/fombok_page.dart' show FombokPage;

export 'src/annotations/fombok_constraints.dart';
export 'src/annotations/fombok_constructors.dart';
export 'src/annotations/fombok_enum.dart';
export 'src/annotations/fombok_field_types.dart';
export 'src/annotations/fombok_message_back.dart';
export 'src/annotations/fombok_model.dart';
export 'src/annotations/fombok_translations.dart';
export 'src/date/fombok_calendar_mark_style.dart';
export 'src/date/fombok_database_type.dart';
export 'src/date/fombok_dates.dart';
export 'src/enum/fombok_enum_mapper.dart';
export 'src/field/fombok_field_descriptor.dart';
export 'src/field/fombok_field_registry.dart';
export 'src/field/fombok_server_errors.dart';
export 'src/field/fombok_translations.dart';
export 'src/field/fombok_field_rules.dart';
export 'src/field/fombok_model_values.dart';
export 'src/field/fombok_placeholders.dart';
export 'src/locale/date_only.dart';
export 'src/locale/documents/documents.dart';
export 'src/locale/email.dart';
export 'src/locale/fombok_locale.dart';
export 'src/locale/locale_defaults.dart';
export 'src/locale/phone/fombok_phone_number.dart';
export 'src/locale/phone/fombok_phone_type.dart';
export 'src/locale/postal_code.dart';
export 'src/money/money.dart';
// HTTP annotations of the Fombok HTTP client (decision 0052). Dio itself is
// never exported: the generated client creates the vendored Dio internally.
export 'src/vendor/retrofit/http.dart'
    show
        Body,
        BodyExtra,
        CacheControl,
        DELETE,
        Field,
        FormUrlEncoded,
        GET,
        HEAD,
        Header,
        Headers,
        HttpMethod,
        Method,
        MultiPart,
        NoBody,
        OPTIONS,
        Parser,
        Part,
        PartMap,
        PATCH,
        Path,
        POST,
        PreventNullToAbsent,
        PUT,
        QUERY,
        Queries,
        Query,
        FombokApi;
export 'src/page/fombok_page.dart';
export 'src/version/fombok_version_floor_exception.dart'
    show FombokVersionFloorException;
export 'src/version/fombok_versions.dart' show FombokVersions;
export 'src/version/runtime_floor.dart' show ensureRuntimeSupported;

/// Short alias of [FombokPage], matching the Spring Data `Page` name of
/// decision 0042. A project that also imports Flutter material can hide this
/// alias or use [FombokPage] to avoid the clash with the `Page` widget.
typedef Page<T> = FombokPage<T>;
