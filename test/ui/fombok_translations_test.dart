/// Widget tests of the translated back-end messages (decision 0094).
library;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/fombok.dart';
import 'package:fombok/ui.dart';
import 'package:material_ui/material_ui.dart';

class _AnyMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _AnyMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      SynchronousFuture<MaterialLocalizations>(
        const DefaultMaterialLocalizations(),
      );

  @override
  bool shouldReload(
    covariant LocalizationsDelegate<MaterialLocalizations> old,
  ) => false;
}

class _AnyWidgetsLocalizationsDelegate
    extends LocalizationsDelegate<WidgetsLocalizations> {
  const _AnyWidgetsLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<WidgetsLocalizations> load(Locale locale) =>
      SynchronousFuture<WidgetsLocalizations>(
        const DefaultWidgetsLocalizations(),
      );

  @override
  bool shouldReload(
    covariant LocalizationsDelegate<WidgetsLocalizations> old,
  ) => false;
}

class _AnyCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const _AnyCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      SynchronousFuture<CupertinoLocalizations>(
        const DefaultCupertinoLocalizations(),
      );

  @override
  bool shouldReload(
    covariant LocalizationsDelegate<CupertinoLocalizations> old,
  ) => false;
}

FombokFieldDescriptor _descriptor({
  required String className,
  bool translatesServerMessages = false,
  bool messageBackAll = true,
}) => FombokFieldDescriptor(
  className: className,
  fieldName: 'email',
  type: FombokFieldType.email,
  optional: false,
  inputFormatter: FombokEmailRule.formatInput,
  parser: FombokEmailRule.parse,
  outputFormatter: FombokEmailRule.formatOutput,
  validator: FombokEmailRule.validate,
  messageBackAll: messageBackAll,
  translatesServerMessages: translatesServerMessages,
);

Widget _app({required Locale locale, required String modelKey}) => MaterialApp(
  locale: locale,
  supportedLocales: <Locale>[locale],
  localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
    _AnyMaterialLocalizationsDelegate(),
    _AnyWidgetsLocalizationsDelegate(),
    _AnyCupertinoLocalizationsDelegate(),
  ],
  home: Scaffold(
    body: Form(
      child: FombokTextField(modelKey: modelKey, field: 'email'),
    ),
  ),
);

void main() {
  setUp(() {
    FombokServerErrors.clear();
    FombokTranslations.clear();
    FombokTranslations.registerAll(const <String, Map<String, String>>{
      'en': <String, String>{'Email already in use': 'Email already in use'},
      'pt-BR': <String, String>{
        'Email already in use': 'E-mail já está em uso',
      },
      'es': <String, String>{
        'Email already in use': 'El correo ya está en uso',
      },
      'zh-Hans': <String, String>{'Email already in use': '邮箱已被使用'},
    });
  });

  tearDown(() {
    FombokServerErrors.clear();
    FombokTranslations.clear();
  });

  testWidgets('@Translations shows the translated message in the four '
      'languages', (tester) async {
    final cases = <(Locale, String)>[
      (const Locale('en'), 'Email already in use'),
      (const Locale('pt', 'BR'), 'E-mail já está em uso'),
      (const Locale('es'), 'El correo ya está en uso'),
      (Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'), '邮箱已被使用'),
    ];
    var index = 0;
    for (final (locale, expected) in cases) {
      final className = 'Translated${index++}';
      FombokFieldDescriptorRegistry.register(
        _descriptor(className: className, translatesServerMessages: true),
      );
      await tester.pumpWidget(_app(locale: locale, modelKey: className));
      FombokServerErrors.setFrom(className, const <String, String>{
        'email': 'Email already in use',
      });
      await tester.pump();
      expect(
        find.text(expected),
        findsOneWidget,
        reason: 'locale $locale should show "$expected"',
      );
    }
  });

  testWidgets('pt and zh bare locales normalize to pt-BR and zh-Hans', (
    tester,
  ) async {
    FombokFieldDescriptorRegistry.register(
      _descriptor(className: 'BarePt', translatesServerMessages: true),
    );
    await tester.pumpWidget(
      _app(locale: const Locale('pt'), modelKey: 'BarePt'),
    );
    FombokServerErrors.setFrom('BarePt', const <String, String>{
      'email': 'Email already in use',
    });
    await tester.pump();
    expect(find.text('E-mail já está em uso'), findsOneWidget);

    FombokFieldDescriptorRegistry.register(
      _descriptor(className: 'BareZh', translatesServerMessages: true),
    );
    await tester.pumpWidget(
      _app(locale: const Locale('zh'), modelKey: 'BareZh'),
    );
    FombokServerErrors.setFrom('BareZh', const <String, String>{
      'email': 'Email already in use',
    });
    await tester.pump();
    expect(find.text('邮箱已被使用'), findsOneWidget);
  });

  testWidgets('a missing key falls back to the original English message', (
    tester,
  ) async {
    FombokFieldDescriptorRegistry.register(
      _descriptor(className: 'MissingKey', translatesServerMessages: true),
    );
    await tester.pumpWidget(
      _app(locale: const Locale('pt', 'BR'), modelKey: 'MissingKey'),
    );
    FombokServerErrors.setFrom('MissingKey', const <String, String>{
      'email': 'Unknown back end message',
    });
    await tester.pump();
    expect(find.text('Unknown back end message'), findsOneWidget);
  });

  testWidgets(
    'without @Translations the raw message is shown even with a map',
    (tester) async {
      FombokFieldDescriptorRegistry.register(
        _descriptor(className: 'RawMessage', translatesServerMessages: false),
      );
      await tester.pumpWidget(
        _app(locale: const Locale('pt', 'BR'), modelKey: 'RawMessage'),
      );
      FombokServerErrors.setFrom('RawMessage', const <String, String>{
        'email': 'Email already in use',
      });
      await tester.pump();
      expect(find.text('Email already in use'), findsOneWidget);
      expect(find.text('E-mail já está em uso'), findsNothing);
    },
  );

  testWidgets('with @Translations and no registered map the original message '
      'is shown', (tester) async {
    FombokTranslations.clear();
    FombokFieldDescriptorRegistry.register(
      _descriptor(className: 'NoMap', translatesServerMessages: true),
    );
    await tester.pumpWidget(
      _app(locale: const Locale('pt', 'BR'), modelKey: 'NoMap'),
    );
    FombokServerErrors.setFrom('NoMap', const <String, String>{
      'email': 'Email already in use',
    });
    await tester.pump();
    expect(find.text('Email already in use'), findsOneWidget);
  });
}
