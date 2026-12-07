import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../status_view.dart';
import '../theme/brand_tokens.dart';
import 'app_icon.dart';
import 'kit.dart';
import 'motion.dart';

const _flowPeriod = Duration(milliseconds: 1400);
const _dotPeriod = Duration(milliseconds: 1800);
const _spinPeriod = Duration(milliseconds: 1100);
const _band = 58.0;

Color toneColor(BrandTokens t, Tone tone) => switch (tone) {
  // Green for "sharing": the brand red would read as stopped or failed.
  Tone.live => t.okSolid,
  Tone.warn => t.warn,
  Tone.err => t.err,
  Tone.idle => t.idle,
};

/// A repeating 0 → 1 phase for ambient motion (the running light, the dot's ring). It ticks about 24 times a second on a
/// timer instead of with every vsync: the eye cannot tell on a slow sweep, and the GPU does a third of the work. It stops
/// when the app leaves the screen, so a node working in the background never wakes the UI.
class _Phase extends ChangeNotifier implements ValueListenable<double> {
  _Phase(this.period);

  static const _step = Duration(milliseconds: 42);

  final Duration period;
  final _watch = Stopwatch();
  Timer? _timer;
  double _value = 0;

  @override
  double get value => _value;

  void run() {
    if (_timer != null) return;

    _watch.start();
    _timer = Timer.periodic(_step, (_) {
      _value = (_watch.elapsedMicroseconds % period.inMicroseconds) / period.inMicroseconds;
      notifyListeners();
    });
  }

  void halt() {
    _timer?.cancel();
    _timer = null;
    _watch
      ..stop()
      ..reset();
  }

  @override
  void dispose() {
    halt();
    super.dispose();
  }
}

class _Clock extends StatefulWidget {
  const _Clock({required this.period, required this.active, required this.builder});

  final Duration period;
  final bool active;
  final Widget Function(BuildContext context, ValueListenable<double> clock) builder;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> with WidgetsBindingObserver {
  late final _Phase _phase = _Phase(widget.period);
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sync();
  }

  @override
  void didUpdateWidget(_Clock old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _visible = state == AppLifecycleState.resumed;
    _sync();
  }

  void _sync() {
    // Tests and reduced-motion settings: no endless animation.
    final animate = widget.active && _visible && !WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;

    animate ? _phase.run() : _phase.halt();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _phase);
}

/// The status dot; while sharing a soft ring is sent out of it every 1.8 s.
class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.tone, required this.pulse, this.size = 10});

  final Tone tone;
  final bool pulse;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colour = toneColor(BrandTokens.of(context), tone);

    return SizedBox(
      width: size + 12,
      height: size + 12,
      child: _Clock(
        period: _dotPeriod,
        active: pulse,
        builder: (context, clock) => RepaintBoundary(
          child: CustomPaint(painter: _DotPainter(colour, size, pulse ? clock : null)),
        ),
      ),
    );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter(this.colour, this.dot, this.clock) : super(repaint: clock);

  final Color colour;
  final double dot;
  final ValueListenable<double>? clock;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final phase = clock?.value;

    if (phase != null) {
      canvas.drawCircle(centre, dot / 2 + 6 * phase, Paint()..color = colour.withValues(alpha: 0.35 * (1 - phase)));
    }

    canvas.drawCircle(centre, dot / 2, Paint()..color = colour);
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.colour != colour || old.dot != dot || old.clock != clock;
}

enum _Wire { idle, flow, broken }

/// RunHarvester → this phone → websites. Jobs come from RunHarvester and leave through the phone, so the phone is in the
/// middle (a bigger, brighter tile with a bold label), never at the start.
class RouteStrip extends StatelessWidget {
  const RouteStrip({super.key, required this.tone, this.spinning = false, this.animate = true, this.traffic = true});

  final Tone tone;

  /// Connecting: only the first wire runs.
  final bool spinning;

  /// Without it the wires are plain lines (the first-run screens).
  final bool animate;

  /// Online: the light runs only while data is moving. An idle, connected route stands still (and costs nothing to draw).
  final bool traffic;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final t = BrandTokens.of(context);
    final (first, second) = switch (tone) {
      Tone.live => (_Wire.flow, _Wire.flow),
      Tone.warn when spinning => (_Wire.flow, _Wire.idle),
      Tone.err => (_Wire.broken, _Wire.idle),
      _ => (_Wire.idle, _Wire.idle),
    };
    final glow = tone == Tone.live ? t.okSolid : null;
    final moving = animate && (tone == Tone.live ? traffic : spinning);

    return _Clock(
      period: _flowPeriod,
      active: moving,
      builder: (context, clock) => Padding(
        // The labels are wider than their tiles and hang centred below them.
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Hop(label: s.routeRunHarvester, me: false, size: 50, child: const AppIcon(Ic.logo, size: 24, color: BrandTokens.logoMark)),
            Expanded(child: _WireView(state: first, clock: moving ? clock : null, tokens: t)),
            _Hop(label: s.routeThisPhone, me: true, size: 58, glow: glow, child: AppIcon(Ic.smartphone, size: 28, color: t.text)),
            Expanded(child: _WireView(state: second, clock: moving ? clock : null, tokens: t)),
            _Hop(label: s.routeWebsites, me: false, size: 50, child: AppIcon(Ic.globe, size: 24, color: t.text2)),
          ],
        ),
      ),
    );
  }
}

class _Hop extends StatelessWidget {
  const _Hop({required this.label, required this.me, required this.size, required this.child, this.glow});

  final String label;
  final bool me;
  final double size;
  final Widget child;
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    // All tiles sit in the same 60 px band, centred, so the wires and the labels line up whatever the tile size.
    return SizedBox(
      width: size,
      height: _band,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: (_band - size) / 2,
            width: size,
            height: size,
            child: Container(
              decoration: BoxDecoration(
                gradient: t.cardGradient,
                borderRadius: BorderRadius.circular(size * 0.32),
                border: Border.all(color: glow ?? (me ? t.text3 : t.borderStrong), width: me ? 1.5 : 1),
                boxShadow: glow == null ? null : [BoxShadow(color: glow!.withValues(alpha: 0.30), blurRadius: 18, spreadRadius: 1)],
              ),
              child: Center(child: child),
            ),
          ),
          Positioned(
            top: _band + 8,
            left: -24,
            width: size + 48,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
              style: ts(me ? t.text : t.text2, BrandTokens.textTechnical, weight: me ? FontWeight.w800 : FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _WireView extends StatelessWidget {
  const _WireView({required this.state, required this.clock, required this.tokens});

  final _Wire state;
  final ValueListenable<double>? clock;
  final BrandTokens tokens;

  @override
  Widget build(BuildContext context) {
    final colour = switch (state) {
      _Wire.idle => tokens.borderStrong,
      _Wire.flow => tokens.okSolid,
      _Wire.broken => tokens.err,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, (_band - 3) / 2, 8, 0),
      child: SizedBox(
        height: 3,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Its own layer: the running light repaints this strip and nothing else.
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(painter: _WirePainter(colour, state == _Wire.flow ? clock : null)),
              ),
            ),
            // The break: a small ✕ badge on the wire (the wire is thin, so the badge is placed, not centred).
            if (state == _Wire.broken)
              Positioned(
                left: 0,
                right: 0,
                top: -9,
                height: 20,
                child: Center(
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(color: tokens.surface, shape: BoxShape.circle, border: Border.all(color: tokens.err.withValues(alpha: 0.5))),
                    child: Center(child: AppIcon(Ic.close, size: 12, color: tokens.err)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A solid line; while traffic flows a short light runs along it in the direction the jobs go.
class _WirePainter extends CustomPainter {
  _WirePainter(this.colour, this.clock) : super(repaint: clock);

  final Color colour;
  final ValueListenable<double>? clock;

  @override
  void paint(Canvas canvas, Size size) {
    final flowing = clock != null;
    final line = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(1.5));

    canvas.drawRRect(line, Paint()..color = flowing ? colour.withValues(alpha: 0.3) : colour);

    if (!flowing) return;

    const light = 28.0;
    final head = (size.width + light) * clock!.value;
    final start = math.max(head - light, 0.0);
    final end = math.min(head, size.width);

    if (end > start) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(start, 0, end, size.height), const Radius.circular(1.5)),
        Paint()
          ..shader = LinearGradient(colors: [colour.withValues(alpha: 0), colour]).createShader(Rect.fromLTRB(head - light, 0, head, 0)),
      );
    }
  }

  @override
  bool shouldRepaint(_WirePainter old) => old.colour != colour || old.clock != clock;
}

/// The app icon drawn live: a white mark on a red gradient tile.
class LogoTile extends StatelessWidget {
  const LogoTile({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * 0.225),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xffff3347), Color(0xffd90d22)],
      ),
    ),
    child: Center(child: AppIcon(Ic.logo, size: size * 0.8, color: const Color(0xffffffff))),
  );
}

/// The logo with a brand-red quarter arc spinning around it while the browser sign-in runs.
class LogoOrb extends StatefulWidget {
  const LogoOrb({super.key, required this.spinning});

  final bool spinning;

  @override
  State<LogoOrb> createState() => _LogoOrbState();
}

class _LogoOrbState extends State<LogoOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(vsync: this, duration: _spinPeriod);

  @override
  void initState() {
    super.initState();
    if (widget.spinning) _spin.repeat();
  }

  @override
  void didUpdateWidget(LogoOrb old) {
    super.didUpdateWidget(old);
    widget.spinning ? _spin.repeat() : _spin.stop();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return SizedBox(
      width: 128,
      height: 128,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.spinning)
            RotationTransition(
              turns: _spin,
              child: RepaintBoundary(child: AppIcon(Ic.arc, size: 116, color: t.brand)),
            ),
          const LogoTile(size: 80),
        ],
      ),
    );
  }
}

/// "▬ ▬  Step 1 of 2".
class StepDashes extends StatelessWidget {
  const StepDashes({super.key, required this.current, required this.total});

  final int current, total;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var step = 1; step <= total; step++) ...[
          AnimatedContainer(
            duration: motionPanel,
            curve: Curves.linear,
            width: 20,
            height: 3,
            decoration: BoxDecoration(color: step <= current ? t.brand : t.track, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 6),
        ],
        Text(AppStrings.of(context).stepOf(current, total), style: ts(t.text2, BrandTokens.textTechnical)),
      ],
    );
  }
}
