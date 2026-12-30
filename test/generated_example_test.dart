import 'dart:typed_data';

import 'package:fombok/example/user_client.dart';
import 'package:fombok/example/user_model.dart';
import 'package:fombok/fombok.dart' hide Headers;
import 'package:fombok/fombok_generated/fombok_registry.dart';
import 'package:fombok/src/vendor/dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Proves that the generated example compiles and works: the registry is the
/// only import point of the generated code (decision 0039), the mapper round
/// trips a model, and the generated client implements the interface.
void main() {
  test('the registry lists the generated example files', () {
    expect(
      fombokGeneratedFiles,
      containsAll([
        'example__user_model.generated.dart',
        'example__user_client.generated.dart',
      ]),
    );
  });

  test('the generated mapper round trips a model', () {
    final user = User(id: 'u-1', name: 'Ada', email: 'ada@example.com');

    final map = user.toMap();
    expect(map, {
      'id': 'u-1',
      'name': 'Ada',
      'email': 'ada@example.com',
      'active': true,
    });

    final decoded = UserMapper.fromMap(map);
    expect(decoded.id, 'u-1');
    expect(decoded.name, 'Ada');
    expect(decoded.email, 'ada@example.com');
    expect(decoded.active, isTrue);
  });

  test('the generated client implements the interface', () {
    final client = UserApiFombokClient(dio: Dio());
    expect(client, isA<UserApi>());
  });

  test('the generated client builds its own Dio without importing vendor', () {
    final client = UserApiFombokClient(baseUrl: 'https://api.example.com');

    expect(client, isA<UserApi>());
  });

  test('the generated client decodes a FombokPage with the routed mapper', () async {
    final adapter = _PageAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    final client = UserApiFombokClient(dio: dio);

    final page = await client.fetchUserPage(0);

    expect(page, isA<FombokPage<User>>());
    expect(page.total, 1);
    expect(page.data.single.name, 'Ada');
    expect(adapter.lastQueryParameters, {'page': 0});
  });

  test('a path parameter is encoded before it reaches the request path', () async {
    final adapter = _RecordingAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    final client = UserApiFombokClient(dio: dio);

    await client.fetchUser('a/b c');

    expect(adapter.lastPath, '/users/a%2Fb%20c');
  });
}

class _RecordingAdapter implements HttpClientAdapter {
  String? lastPath;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastPath = options.path;
    return ResponseBody.fromString(
      '{"id":"u-1","name":"Ada","email":"ada@example.com","active":true}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _PageAdapter implements HttpClientAdapter {
  Map<String, dynamic>? lastQueryParameters;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastQueryParameters = options.queryParameters;
    return ResponseBody.fromString(
      '{"content":[{"id":"u-1","name":"Ada","email":"ada@example.com",'
      '"active":true}],"totalElements":1,"totalPages":1,"number":0,"size":1}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
