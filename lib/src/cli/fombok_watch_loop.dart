/// Watch loop of `fombok start` without parsing build_runner console text
/// (decision 0084).
///
/// The loop owns the lifecycle: it polls a project signature, debounces rapid
/// saves, prints the yellow `Generating...` line through [onBuildStarted],
/// runs one `build_runner build` through [runBuild], and reports the result
/// through [onBuildFinished]. A failed build never ends the loop; the next
/// save triggers another build. [stop] ends the loop and never starts a new
/// build.
library;

import 'dart:async';

/// Returns a comparable signature of the watched project state.
typedef FombokWatchSignature = String Function();

/// Runs one build and returns its process exit code.
typedef FombokWatchBuild = Future<int> Function();

/// Waits for one duration. Tests inject a fast or controlled implementation.
typedef FombokWatchWait = Future<void> Function(Duration duration);

/// Polling and building loop of the watcher.
class FombokWatchLoop {
  /// Creates the loop with the injectable seams.
  ///
  /// [stop] completes when the user asks to stop. [wait] replaces the timer
  /// for tests; the production loop wakes immediately when [stop] completes.
  FombokWatchLoop({
    required FombokWatchSignature signature,
    required FombokWatchBuild runBuild,
    required void Function() onBuildStarted,
    required void Function(int exitCode) onBuildFinished,
    Future<void>? stop,
    this.pollInterval = const Duration(milliseconds: 400),
    this.debounce = const Duration(milliseconds: 150),
    FombokWatchWait? wait,
  }) : _signature = signature,
       _runBuild = runBuild,
       _onBuildStarted = onBuildStarted,
       _onBuildFinished = onBuildFinished,
       _wait = wait,
       _stop = Completer<void>() {
    stop?.then((_) => _markStopped());
  }

  final FombokWatchSignature _signature;
  final FombokWatchBuild _runBuild;
  final void Function() _onBuildStarted;
  final void Function(int exitCode) _onBuildFinished;
  final FombokWatchWait? _wait;
  final Completer<void> _stop;

  /// Interval between signature polls.
  final Duration pollInterval;

  /// Quiet period after a detected change before running the build.
  final Duration debounce;

  bool _stopped = false;
  Completer<void>? _waiter;
  Timer? _timer;

  /// Runs the initial build, then watches until [stop] completes. Returns 0.
  Future<int> run() async {
    if (_stopped) {
      return 0;
    }
    if (!await _runOneBuild()) {
      return 0;
    }
    var last = _signature();
    while (!_stopped) {
      await _waitFor(pollInterval);
      if (_stopped) {
        break;
      }
      final current = _signature();
      if (current == last) {
        continue;
      }
      await _waitFor(debounce);
      if (_stopped) {
        break;
      }
      final due = _signature();
      if (due == last) {
        continue;
      }
      last = due;
      if (!await _runOneBuild()) {
        break;
      }
      last = _signature();
    }
    return 0;
  }

  Future<bool> _runOneBuild() async {
    if (_stopped) {
      return false;
    }
    _onBuildStarted();
    final exitCode = await _runBuild();
    if (_stopped) {
      return false;
    }
    _onBuildFinished(exitCode);
    return true;
  }

  Future<void> _waitFor(Duration duration) {
    if (_stopped) {
      return Future<void>.value();
    }
    final injected = _wait;
    if (injected != null) {
      return injected(duration);
    }
    if (duration <= Duration.zero) {
      return Future<void>.delayed(Duration.zero);
    }
    final completer = Completer<void>();
    _waiter = completer;
    _timer = Timer(duration, () {
      if (identical(_waiter, completer)) {
        _waiter = null;
        _timer = null;
      }
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    return completer.future;
  }

  void _markStopped() {
    _stopped = true;
    _timer?.cancel();
    _timer = null;
    final waiter = _waiter;
    _waiter = null;
    if (waiter != null && !waiter.isCompleted) {
      waiter.complete();
    }
    if (!_stop.isCompleted) {
      _stop.complete();
    }
  }
}
