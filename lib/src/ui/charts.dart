import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// The chart shows this many samples (about 30 s at two updates a second).
const liveWindow = 60;

/// Download and upload speed over the last 30 s on one scale. Every new sample slides the lines one step to the left,
/// so the chart moves smoothly instead of jumping twice a second.
class LiveChart extends StatefulWidget {
  const LiveChart({super.key, required this.down, required this.up, required this.top, required this.downColor, required this.upColor, required this.gridColor});

  final List<int> down, up;

  /// The scale's full height in bytes per second.
  final int top;
  final Color downColor, upColor, gridColor;

  @override
  State<LiveChart> createState() => _LiveChartState();
}

/// 0 → 1 over 500 ms after every sample, stepped about 30 times a second: the chart glides, the GPU does half the work.
class _Slide extends ChangeNotifier {
  static const _span = Duration(milliseconds: 500);
  static const _step = Duration(milliseconds: 33);

  final _watch = Stopwatch();
  Timer? _timer;
  double value = 1;

  void forward() {
    _watch.reset();
    _watch.start();
    value = 0;
    _timer ??= Timer.periodic(_step, (timer) {
      value = (_watch.elapsedMicroseconds / _span.inMicroseconds).clamp(0.0, 1.0);

      if (value >= 1) {
        timer.cancel();
        _timer = null;
        _watch.stop();
      }

      notifyListeners();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class _LiveChartState extends State<LiveChart> {
  final _slide = _Slide();
  int _seen = 0;

  @override
  void didUpdateWidget(LiveChart old) {
    super.didUpdateWidget(old);

    // The window stops growing once full; a changing last value is what marks a new sample then.
    final marker = widget.down.length * 1000003 + (widget.down.isEmpty ? 0 : widget.down.last) + (widget.up.isEmpty ? 0 : widget.up.last);

    if (marker != _seen) {
      _seen = marker;

      if (!WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations) _slide.forward();
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 130,
    // The slide repaints the chart's own layer only; no widget is rebuilt per frame.
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _LivePainter(widget.down, widget.up, widget.top, widget.downColor, widget.upColor, widget.gridColor, _slide),
      ),
    ),
  );
}

class _LivePainter extends CustomPainter {
  _LivePainter(this.down, this.up, this.top, this.downColor, this.upColor, this.gridColor, this.clock) : super(repaint: clock);

  final List<int> down, up;
  final int top;
  final Color downColor, upColor, gridColor;
  final _Slide clock;

  double get slide => clock.value;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);

    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (var i = 0; i <= 3; i++) {
      final y = (size.height - 1) * i / 3 + 0.5;

      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    _series(canvas, size, down, downColor, fill: true);
    _series(canvas, size, up, upColor);
  }

  void _series(Canvas canvas, Size size, List<int> samples, Color color, {bool fill = false}) {
    if (samples.length < 2) return;

    final step = size.width / (liveWindow - 1);
    // New samples enter on the right and push the line left by one step over the slide.
    final shift = step * (1 - Curves.linear.transform(slide));
    final offset = size.width - step * (samples.length - 1) + shift;
    final path = Path();

    for (var i = 0; i < samples.length; i++) {
      final x = offset + step * i;
      final y = (size.height - 2) * (1 - (samples[i] / top).clamp(0.0, 1.0)) + 1;

      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }

    if (fill) {
      final area = Path.from(path)
        ..lineTo(offset + step * (samples.length - 1), size.height)
        ..lineTo(offset, size.height)
        ..close();

      canvas.drawPath(
        area,
        Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0)]).createShader(Offset.zero & size),
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = fill ? 2.5 : 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );

    // The newest sample: a dot with a halo, so the eye knows where "now" is.
    final lastX = offset + step * (samples.length - 1);
    final lastY = (size.height - 2) * (1 - (samples.last / top).clamp(0.0, 1.0)) + 1;

    if (fill && lastX <= size.width + 1) {
      canvas.drawCircle(Offset(math.min(lastX, size.width - 4), lastY), 7, Paint()..color = color.withValues(alpha: 0.2));
      canvas.drawCircle(Offset(math.min(lastX, size.width - 4), lastY), 3.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_LivePainter old) => true;
}

/// Traffic per local hour of today: 24 bars scaled to the busiest hour. Bars grow to a new value over 480 ms.
class HourBars extends StatefulWidget {
  const HourBars({super.key, required this.hourly, required this.barColor, required this.trackColor, required this.currentHour});

  final List<int> hourly;
  final Color barColor, trackColor;

  /// Hours after this one have not happened yet and are dimmed.
  final int currentHour;

  @override
  State<HourBars> createState() => _HourBarsState();
}

class _HourBarsState extends State<HourBars> with SingleTickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(vsync: this, duration: motionData);
  late List<double> _from = _fractions(widget.hourly);
  late List<double> _to = _from;

  static List<double> _fractions(List<int> hourly) {
    final busiest = hourly.fold<int>(0, math.max);

    return [for (final bytes in hourly) busiest == 0 ? 0.0 : bytes / busiest];
  }

  @override
  void initState() {
    super.initState();
    _grow.value = 1;
  }

  @override
  void didUpdateWidget(HourBars old) {
    super.didUpdateWidget(old);

    final next = _fractions(widget.hourly);

    if (next.toString() != _to.toString()) {
      final t = easeOut.transform(_grow.value);

      _from = [for (var i = 0; i < next.length; i++) _from[i] + (_to[i] - _from[i]) * t];
      _to = next;
      _grow.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _grow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 110,
    child: RepaintBoundary(
      child: AnimatedBuilder(
        animation: _grow,
        builder: (context, _) {
          final t = easeOut.transform(_grow.value);

          return CustomPaint(
            size: Size.infinite,
            painter: _HourPainter(
              [for (var i = 0; i < _to.length; i++) _from[i] + (_to[i] - _from[i]) * t],
              widget.hourly,
              widget.barColor,
              widget.trackColor,
              widget.currentHour,
            ),
          );
        },
      ),
    ),
  );
}

class _HourPainter extends CustomPainter {
  _HourPainter(this.fractions, this.hourly, this.barColor, this.trackColor, this.currentHour);

  final List<double> fractions;
  final List<int> hourly;
  final Color barColor, trackColor;
  final int currentHour;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 3.0;
    final width = (size.width - gap * (fractions.length - 1)) / fractions.length;

    for (var i = 0; i < fractions.length; i++) {
      final empty = hourly[i] == 0;
      final height = empty ? 2.0 : math.max(2.0, size.height * fractions[i]);
      final opacity = i > currentHour ? 0.35 : 1.0;

      final rect = Rect.fromLTWH(i * (width + gap), size.height - height, width, height);
      final paint = Paint();

      if (empty) {
        paint.color = trackColor.withValues(alpha: opacity);
      } else {
        paint.shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [barColor.withValues(alpha: opacity), barColor.withValues(alpha: 0.4 * opacity)]).createShader(rect);
      }

      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(3)), paint);
    }
  }

  @override
  bool shouldRepaint(_HourPainter old) => true;
}
