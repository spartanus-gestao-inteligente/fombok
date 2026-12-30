import 'package:fombok/src/naming/fombok_generated_names.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FombokGeneratedNames', () {
    test('two models with the same name in different folders do not collide', () {
      expect(
        FombokGeneratedNames.fileNameFor('lib/features/user/model.dart'),
        'features__user__model.generated.dart',
      );
      expect(
        FombokGeneratedNames.fileNameFor('lib/features/order/model.dart'),
        'features__order__model.generated.dart',
      );
    });

    test('a file directly under lib keeps its name', () {
      expect(
        FombokGeneratedNames.fileNameFor('lib/user.dart'),
        'user.generated.dart',
      );
    });

    test('a path outside lib is refused', () {
      expect(
        () => FombokGeneratedNames.fileNameFor('test/user.dart'),
        throwsArgumentError,
      );
      expect(
        () => FombokGeneratedNames.fileNameFor('lib/user.txt'),
        throwsArgumentError,
      );
    });

    test('a double underscore in the source name is reported as a clash', () {
      final clashes = FombokGeneratedNames.collisions([
        'lib/a__b.dart',
        'lib/a/b.dart',
        'lib/c.dart',
      ]);
      expect(clashes, hasLength(1));
      expect(clashes.keys.single, 'a__b.generated.dart');
      expect(clashes.values.single, ['lib/a__b.dart', 'lib/a/b.dart']);
    });
  });
}
