/// Generates the API client implementation of one source file, as a
/// standalone library, driving the Fombok HTTP client generator.
///
/// The source file carries an abstract class marked with `@FombokApi` and the
/// HTTP method annotations of the Fombok HTTP client.
/// The implementation is emitted in `lib/fombok_generated/` (decision 0039),
/// so the class is public: a private name would not cross the library border.
library;

import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:build/build.dart';
import 'package:fombok/src/vendor/retrofit/http.dart' as retrofit_http;
import 'package:fombok/src/vendor/retrofit_generator/src/generator.dart';
import 'package:source_gen/source_gen.dart';

import 'fombok_generation_exception.dart';

/// Generates the client implementations of one library.
class FombokClientCodeGenerator {
  const FombokClientCodeGenerator();

  static final TypeChecker _fombokApi = TypeChecker.typeNamed(
    retrofit_http.FombokApi,
  );
  static final TypeChecker _body = TypeChecker.typeNamed(retrofit_http.Body);

  /// Whether [library] declares a public class marked with `@FombokApi`.
  ///
  /// The class is recognised by the Fombok HTTP client annotation the
  /// developer writes on the interface (decision 0060).
  static bool containsClient(LibraryElement library) => library.classes.any(
    (element) =>
        !(element.name ?? '').startsWith('_') &&
        _fombokApi.hasAnnotationOf(element),
  );

  /// Returns the implementation classes of [library], which lives at
  /// [sourcePath].
  Future<String> generate({
    required LibraryElement library,
    required String sourcePath,
    required BuildStep buildStep,
    Set<String> mappableTypes = const {},
  }) async {
    final clients = library.classes
        .where(
          (element) =>
              !(element.name ?? '').startsWith('_') &&
              _fombokApi.hasAnnotationOf(element),
        )
        .toList(growable: false);
    if (clients.isEmpty) {
      throw FombokGenerationException(
        '$sourcePath lists no public class marked with @FombokApi. Mark the '
        'client or exclude the file in fombok.yaml.',
      );
    }

    final output = <String>[];
    for (final client in clients) {
      final DartObject? annotation = _fombokApi.firstAnnotationOf(client);
      if (annotation == null) {
        continue;
      }
      // The implementation is a public class of its own library, so it is
      // named after the interface it implements.
      final generator = RetrofitGenerator(
        RetrofitOptions(
          className: '${client.name}FombokClient',
          mappedModelTypes: mappableTypes,
        ),
      );
      final className = '${client.name}FombokClient';
      var generated = generator.generateForAnnotatedElement(
        client,
        ConstantReader(annotation),
        buildStep,
      );
      generated = _internalDioConstructor(generated, className);
      generated = _routeBodySerializationToMapper(
        generated,
        client,
        mappableTypes,
      );
      output.add(generated);
    }
    return _routeModelDecodingToMapper(output.join('\n\n'), mappableTypes);
  }

  /// The HTTP client generator expects a serialisable model to expose
  /// `toJson()`. A Fombok model carries no generated method on the class: the generated mapper
  /// library adds a `toMap()` extension. When the body has no `toJson`, the
  /// upstream generator leaves the raw object in `_data`, which Dio cannot
  /// encode. Route the request body of a mapped model through the generated
  /// `toMap()` extension instead (decision 0061).
  String _routeBodySerializationToMapper(
    String code,
    ClassElement client,
    Set<String> mappableTypes,
  ) {
    final bodyParameters = <String, bool>{};
    for (final method in client.methods) {
      if (method.isStatic) {
        continue;
      }
      for (final parameter in method.formalParameters) {
        if (!_body.hasAnnotationOf(parameter)) {
          continue;
        }
        final type = parameter.type.element;
        final typeName = type == null ? null : type.name;
        if (typeName == null || !mappableTypes.contains(typeName)) {
          continue;
        }
        bodyParameters[parameter.name ?? ''] =
            parameter.type.nullabilitySuffix == NullabilitySuffix.question;
      }
    }
    var result = code;
    for (final entry in bodyParameters.entries) {
      if (entry.key.isEmpty) {
        continue;
      }
      final name = RegExp.escape(entry.key);
      final call = entry.value
          ? '${entry.key}?.toMap()'
          : '${entry.key}.toMap()';
      final pattern = RegExp('(final _data = )$name;');
      result = result.replaceAllMapped(
        pattern,
        (match) => '${match.group(1)}$call;',
      );
    }
    return result;
  }

  /// Replaces the generator positional-dio constructor by one that creates the
  /// vendored Dio internally when the caller does not pass one, so a consumer
  /// never imports a vendor path (decision 0052).
  String _internalDioConstructor(String code, String className) {
    final pattern = RegExp(
      r'\b' +
          RegExp.escape(className) +
          r'\(this\._dio, \{this\.baseUrl, this\.errorLogger\}\);',
    );
    if (!pattern.hasMatch(code)) {
      return code;
    }
    return code.replaceFirst(
      pattern,
      '$className({this.baseUrl, Dio? dio, this.errorLogger})\n'
      '      : _dio = dio ?? Dio(BaseOptions(baseUrl: baseUrl ?? \'\'));',
    );
  }

  /// The HTTP client generator calls `Model.fromJson` with a decoded map, the
  /// json_serializable shape. Fombok maps a model without touching its class (decision 0019), so
  /// the generated mapper is the one that knows how to decode it, and the map
  /// enters through `ModelMapper.fromMap`. The inner mapper of a generic
  /// wrapper such as `FombokPage<User>` is routed the same way.
  String _routeModelDecodingToMapper(String code, Set<String> mappableTypes) {
    var result = code;
    for (final type in mappableTypes) {
      result = result.replaceAll('$type.fromJson(', '${type}Mapper.fromMap(');
    }
    return result;
  }
}
