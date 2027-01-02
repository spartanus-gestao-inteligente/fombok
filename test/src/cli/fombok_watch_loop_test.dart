import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/cli/fombok_watch_loop.dart';

void main() {
  test('runs the initial build and stops without a second build', () async {
    final stop = Completer<void>();
    final events = <String>[];
    var builds = 0;
    var waitCalls = 0;
    final loop = FombokWatchLoop(
      signature: () => 'a',
      runBuild: () async {
        builds++;
        return 0;
      },
      onBuildStarted: () => events.add('start'),
      onBuildFinished: (code) => events.add('end:$code'),
      stop: stop.future,
      pollInterval: Duration.zero,
      debounce: Duration.zero,
      wait: (duration) async {
        waitCalls++;
        if (waitCalls == 1) {
          stop.complete();
        }
      },
    );

    final code = await loop.run();
    expect(code, 0);
    expect(builds, 1);
    expect(events, ['start', 'end:0']);
  });

  test('a signature change triggers one build after debounce', () async {
    final stop = Completer<void>();
    final events = <String>[];
    var current = 'a';
    var builds = 0;
    var waits = 0;
    final loop = FombokWatchLoop(
      signature: () => current,
      runBuild: () async {
        builds++;
        return 0;
      },
      onBuildStarted: () => events.add('start'),
      onBuildFinished: (code) => events.add('end:$code'),
      stop: stop.future,
      pollInterval: const Duration(milliseconds: 10),
      debounce: const Duration(milliseconds: 5),
      wait: (duration) async {
        waits++;
        if (waits == 1) {
          current = 'b';
        } else if (waits == 3) {
          stop.complete();
        }
      },
    );

    final code = await loop.run();
    expect(code, 0);
    expect(builds, 2);
    expect(events, ['start', 'end:0', 'start', 'end:0']);
  });

  test(
    'debounce coalesces rapid changes and uses the latest signature',
    () async {
      final stop = Completer<void>();
      var current = 'a';
      var builds = 0;
      var waits = 0;
      final loop = FombokWatchLoop(
        signature: () => current,
        runBuild: () async {
          builds++;
          return 0;
        },
        onBuildStarted: () {},
        onBuildFinished: (_) {},
        stop: stop.future,
        wait: (duration) async {
          waits++;
          if (waits == 1) {
            current = 'b';
          } else if (waits == 2) {
            current = 'c';
          } else {
            stop.complete();
          }
        },
      );

      await loop.run();
      expect(builds, 2);
    },
  );

  test('a failed build keeps the loop alive for the next save', () async {
    final stop = Completer<void>();
    final results = <int>[];
    var current = 'a';
    var builds = 0;
    var waits = 0;
    final loop = FombokWatchLoop(
      signature: () => current,
      runBuild: () async {
        builds++;
        return builds == 1 ? 0 : 1;
      },
      onBuildStarted: () {},
      onBuildFinished: results.add,
      stop: stop.future,
      wait: (duration) async {
        waits++;
        if (waits == 1) {
          current = 'b';
        } else if (waits == 3) {
          current = 'c';
        } else if (waits == 5) {
          stop.complete();
        }
      },
    );

    await loop.run();
    expect(builds, 3);
    expect(results, [0, 1, 1]);
  });

  test('stop during a build skips the result and ends the loop', () async {
    final stop = Completer<void>();
    final events = <String>[];
    var builds = 0;
    final loop = FombokWatchLoop(
      signature: () => 'a',
      runBuild: () async {
        builds++;
        stop.complete();
        return 1;
      },
      onBuildStarted: () => events.add('start'),
      onBuildFinished: (code) => events.add('end:$code'),
      stop: stop.future,
      wait: (duration) async {},
    );

    final code = await loop.run();
    expect(code, 0);
    expect(builds, 1);
    expect(events, ['start']);
  });
}
