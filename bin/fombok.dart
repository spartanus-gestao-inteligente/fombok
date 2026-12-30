import 'dart:io';

import 'package:fombok/src/cli/fombok_cli.dart';

Future<void> main(List<String> arguments) async {
  exitCode = await FombokCli().run(arguments);
}
