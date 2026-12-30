import 'dart:convert';
import 'dart:io';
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
        'models/example__user_model.generated.dart',
        'api/example__user_client.generated.dart',
        'enums/example__order_model.generated.dart',
        'validations/example__order_model.generated.dart',
      ]),
    );
  });

  test('the QUERY annotation and HttpMethod.QUERY are exported', () {
    const query = QUERY('/search');
    expect(query.method, 'QUERY');
    expect(query.path, '/search');
    expect(HttpMethod.QUERY, 'QUERY');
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

  test(
    'the generated client decodes a FombokPage with the routed mapper',
    () async {
      final adapter = _PageAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final client = UserApiFombokClient(dio: dio);

      final page = await client.fetchUserPage(0);

      expect(page, isA<FombokPage<User>>());
      expect(page.total, 1);
      expect(page.data.single.name, 'Ada');
      expect(adapter.lastQueryParameters, {'page': 0});
    },
  );

  test('a QUERY method sends HTTP QUERY with body, query and header', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    String? method;
    Uri? uri;
    String? body;
    String? trace;
    server.listen((request) async {
      method = request.method;
      uri = request.uri;
      body = await utf8.decoder.bind(request).join();
      trace = request.headers.value('X-Trace');
      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode([
          {
            'id': 'u-1',
            'name': 'Ada',
            'email': 'ada@example.com',
            'active': true,
          },
        ]),
      );
      await request.response.close();
    });
    final client = UserApiFombokClient(
      baseUrl: 'http://127.0.0.1:${server.port}',
    );

    final users = await client.searchUsers(
      <String, dynamic>{'name': 'Ada'},
      'admin',
      'trace-1',
    );

    expect(method, 'QUERY');
    expect(uri!.path, '/users/search');
    expect(uri!.queryParameters, {'role': 'admin'});
    expect(body, contains('Ada'));
    expect(trace, 'trace-1');
    expect(users.single.name, 'Ada');
  });

  test(
    'a path parameter is encoded before it reaches the request path',
    () async {
      final adapter = _RecordingAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final client = UserApiFombokClient(dio: dio);

      await client.fetchUser('a/b c');

      expect(adapter.lastPath, '/users/a%2Fb%20c');
    },
  );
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
