import 'dart:ui' show FrameTiming;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/scheduler.dart' show SchedulerBinding;

/// Frame statistics for performance work: `flutter build apk --release --dart-define=PERF=true`, then
/// `adb logcat -s flutter`. Without the flag the whole thing is compiled out.
const _enabled = bool.fromEnvironment('PERF');
const _windowSeconds = 5;

void startPerfProbe() {
  if (!_enabled) return;

  final build = <double>[], raster = <double>[];
  var since = DateTime.now();

  SchedulerBinding.instance.addTimingsCallback((timings) {
    for (final FrameTiming t in timings) {
      build.add(t.buildDuration.inMicroseconds / 1000);
      raster.add(t.rasterDuration.inMicroseconds / 1000);
    }

    final elapsed = DateTime.now().difference(since).inSeconds;

    if (elapsed < _windowSeconds) return;

    double pct(List<double> v, double p) => (List.of(v)..sort())[((v.length - 1) * p).round()];

    if (build.isNotEmpty) {
      final slow = [for (var i = 0; i < build.length; i++) if (build[i] > 16 || raster[i] > 16) 1].length;

      debugPrint(
        'PERF ${build.length / elapsed} fps | build p50 ${pct(build, .5).toStringAsFixed(1)} p95 ${pct(build, .95).toStringAsFixed(1)} '
        'max ${pct(build, 1).toStringAsFixed(1)} | raster p50 ${pct(raster, .5).toStringAsFixed(1)} p95 ${pct(raster, .95).toStringAsFixed(1)} '
        'max ${pct(raster, 1).toStringAsFixed(1)} | slow $slow/${build.length}',
      );
    }

    build.clear();
    raster.clear();
    since = DateTime.now();
  });
}
