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
}
