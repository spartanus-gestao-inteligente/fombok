import 'dart:typed_data';

import 'package:fombok/example/user_client.dart';
import 'package:fombok/example/user_model.dart';
import 'package:fombok/fombok_generated/fombok_registry.dart';
import 'package:fombok/src/vendor/dio/dio.dart';
import 'package:test/test.dart';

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
      'ID': 'u-1',
      'NAME': 'Ada',
      'EMAIL': 'ada@example.com',
      'ACTIVE': true,
    });

    final decoded = UserMapper.fromMap(map);
    expect(decoded.id, 'u-1');
    expect(decoded.name, 'Ada');
    expect(decoded.email, 'ada@example.com');
    expect(decoded.active, isTrue);
  });

  test('the generated client implements the interface', () {
    final client = UserApiFombokClient(Dio());
    expect(client, isA<UserApi>());
  });

  test('a path parameter is encoded before it reaches the request path', () async {
    final adapter = _RecordingAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    final client = UserApiFombokClient(dio);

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
      '{"ID":"u-1","NAME":"Ada","EMAIL":"ada@example.com","ACTIVE":true}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
