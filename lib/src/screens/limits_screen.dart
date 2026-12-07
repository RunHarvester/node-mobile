import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../limits_math.dart';
import '../model.dart';
import '../rust/api.dart';
import '../theme/brand_tokens.dart';
import '../ui/controls.dart';
import '../ui/app_icon.dart';
import '../ui/kit.dart';

/// Limits: speed and daily cap, the weekly schedule, the two pause switches and the UDP switch (`limits_tab.rs`).
class LimitsScreen extends StatelessWidget {
  const LimitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final t = BrandTokens.of(context);
    final model = ModelScope.of(context);
    final limits = model.settings?.limits;

    if (limits == null) return const SizedBox.shrink();

    Future<void> save(LimitsView next) async {
      final messenger = ScaffoldMessenger.of(context);

      try {
        await model.api.setLimits(next);
        await model.reloadSettings();
      } catch (error) {
        messenger.showSnackBar(SnackBar(content: Text(s.limitsFailed(error.toString()))));
      }
    }

    // Every field the screen does not edit is carried over: the core stores the whole set on each save.
    LimitsView copy({Object? speed = _keep, Object? cap = _keep, List<ScheduleView>? schedule, bool? battery, bool? metered, bool? udp}) => LimitsView(
      maxBytesPerSec: identical(speed, _keep) ? limits.maxBytesPerSec : speed as int?,
      dailyCapBytes: identical(cap, _keep) ? limits.dailyCapBytes : cap as int?,
      schedule: schedule ?? limits.schedule,
      pauseOnBattery: battery ?? limits.pauseOnBattery,
      pauseOnMetered: metered ?? limits.pauseOnMetered,
      uploadLimitMbps: limits.uploadLimitMbps,
      monthlyLimitGb: limits.monthlyLimitGb,
      allowUdp: udp ?? limits.allowUdp,
      allowLocalNetwork: limits.allowLocalNetwork,
    );

    final speeds = speedPresets();
    final caps = capPresets();

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, tabBarInset(context) + 6),
      children: [
        Panel(
          title: s.limitsTitle,
          note: s.limitsNote,
          children: [
            _PresetRow(
              first: true,
              icon: Ic.gauge,
              title: s.limitSpeed,
              presets: speeds,
              current: limits.maxBytesPerSec,
              format: formatSpeedLimit,
              noLimit: s.limitNone,
              onChanged: (v) => save(copy(speed: v)),
            ),
            _PresetRow(
              icon: Ic.layers,
              title: s.limitDailyCap,
              presets: caps,
              current: limits.dailyCapBytes,
              format: formatBytes,
              noLimit: s.limitNone,
              onChanged: (v) => save(copy(cap: v)),
            ),
            PanelRow(
              icon: Ic.clock,
              title: s.limitSchedule,
              hint: s.limitScheduleHint,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
              child: ScheduleGrid(
                key: ValueKey(limits.schedule.length),
                grid: gridFromSchedule(limits.schedule),
                weekdays: [s.weekdayMon, s.weekdayTue, s.weekdayWed, s.weekdayThu, s.weekdayFri, s.weekdaySat, s.weekdaySun],
                onChanged: (grid) {
                  final schedule = scheduleFromGrid(grid);

                  if (schedule == null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.limitsKeepOneHour)));
                    model.reloadSettings();
                    return;
                  }

                  save(copy(schedule: schedule));
                },
              ),
            ),
            PanelRow(
              icon: Ic.battery,
              title: s.limitBattery,
              hint: s.limitBatteryHint,
              trailing: Toggle(value: limits.pauseOnBattery, onChanged: (v) => save(copy(battery: v))),
              onTap: () => save(copy(battery: !limits.pauseOnBattery)),
            ),
            PanelRow(
              icon: Ic.wifi,
              title: s.limitMetered,
              hint: s.limitMeteredHint,
              trailing: Toggle(value: limits.pauseOnMetered, onChanged: (v) => save(copy(metered: v))),
              onTap: () => save(copy(metered: !limits.pauseOnMetered)),
            ),
            PanelRow(
              icon: Ic.globe,
              title: s.limitUdp,
              hint: s.limitUdpHint,
              trailing: Toggle(value: limits.allowUdp, onChanged: (v) => save(copy(udp: v))),
              onTap: () => save(copy(udp: !limits.allowUdp)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(limitsSummary(s, limits), textAlign: TextAlign.center, style: ts(t.text3, BrandTokens.textNote)),
      ],
    );
  }
}

const _keep = Object();

/// A row with an icon tile, the title and the value in monospace, and the slider under them.
class _PresetRow extends StatefulWidget {
  const _PresetRow({
    this.first = false,
    required this.icon,
    required this.title,
    required this.presets,
    required this.current,
    required this.format,
    required this.noLimit,
    required this.onChanged,
  });

  final bool first;
  final String icon, title, noLimit;
  final List<int> presets;
  final int? current;
  final String Function(int) format;
  final void Function(int?) onChanged;

  @override
  State<_PresetRow> createState() => _PresetRowState();
}

class _PresetRowState extends State<_PresetRow> {
  int? _shown;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);
    final stop = _shown ?? stopFor(widget.current, widget.presets);
    final value = limitAt(stop, widget.presets);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
      decoration: BoxDecoration(border: widget.first ? null : Border(top: BorderSide(color: t.divider))),
      child: Column(
        children: [
          Row(
            children: [
              Tile(icon: widget.icon),
              const SizedBox(width: 12),
              Expanded(child: Text(widget.title, style: ts(t.text, 15, weight: FontWeight.w700))),
              Text(value == null ? widget.noLimit : widget.format(value), style: ts(t.text, 15, weight: FontWeight.w700, mono: true)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 54),
            child: StopSlider(
              stops: stopCount(widget.presets),
              stop: stop,
              onPreview: (v) => setState(() => _shown = v),
              onChanged: (v) {
                setState(() => _shown = v);
                widget.onChanged(limitAt(v, widget.presets));
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  void didUpdateWidget(_PresetRow old) {
    super.didUpdateWidget(old);
    // The saved value arrived: follow it again.
    if (old.current != widget.current) _shown = null;
  }
}

/// 7 days by 24 hours; dragging paints cells with the state of the first one touched.
class ScheduleGrid extends StatefulWidget {
  const ScheduleGrid({super.key, required this.grid, required this.weekdays, required this.onChanged});

  final WeekGrid grid;
  final List<String> weekdays;
  final void Function(WeekGrid) onChanged;

  @override
  State<ScheduleGrid> createState() => _ScheduleGridState();
}

class _ScheduleGridState extends State<ScheduleGrid> {
  late final WeekGrid _grid = [for (final row in widget.grid) [...row]];
  bool? _paint;
  int _version = 0;

  void _touch(Offset position, double cell, double labelWidth) {
    final hour = ((position.dx - labelWidth) / cell).floor();
    final day = (position.dy / cell).floor();

    if (hour < 0 || hour >= hoursPerDay || day < 0 || day >= daysPerWeek) return;

    _paint ??= !_grid[day][hour];

    if (_grid[day][hour] != _paint) {
      HapticFeedback.selectionClick();
      setState(() {
        _grid[day][hour] = _paint!;
        _version++;
      });
    }
  }

  void _end() {
    _paint = null;
    widget.onChanged(_grid);
  }

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return LayoutBuilder(
      builder: (_, box) {
        const labelWidth = 38.0;
        final cell = (box.maxWidth - labelWidth) / hoursPerDay;

        return GestureDetector(
          onTapDown: (d) => _touch(d.localPosition, cell, labelWidth),
          onTapUp: (_) => _end(),
          onTapCancel: () => _paint = null,
          onPanStart: (d) => _touch(d.localPosition, cell, labelWidth),
          onPanUpdate: (d) => _touch(d.localPosition, cell, labelWidth),
          onPanEnd: (_) => _end(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // One painted layer: a drag changes cells without building 168 widgets.
              RepaintBoundary(
                child: CustomPaint(
                  size: Size(box.maxWidth, cell * daysPerWeek),
                  painter: _GridPainter(_grid, widget.weekdays, cell, labelWidth, t.brandHi, t.brandLo, t.track.withValues(alpha: 0.35), t.text2, _version),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: labelWidth, top: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [for (final tick in ['00', '06', '12', '18', '24']) Text(tick, style: ts(t.text3, BrandTokens.textLabel, mono: true))],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.grid, this.weekdays, this.cell, this.labelWidth, this.on, this.onLow, this.off, this.label, this.version);

  final WeekGrid grid;
  final List<String> weekdays;
  final double cell, labelWidth;
  final Color on, onLow, off, label;
  final int version;

  @override
  void paint(Canvas canvas, Size size) {
    final onPaint = Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [on, onLow]).createShader(Offset.zero & size);
    final offPaint = Paint()..color = off;

    for (var day = 0; day < daysPerWeek; day++) {
      final text = TextPainter(
        text: TextSpan(text: weekdays[day], style: ts(label, BrandTokens.textLabel, weight: FontWeight.w600, mono: true)),
        textDirection: TextDirection.ltr,
      )..layout();

      text.paint(canvas, Offset(0, day * cell + (cell - text.height) / 2));

      for (var hour = 0; hour < hoursPerDay; hour++) {
        final rect = Rect.fromLTWH(labelWidth + hour * cell + 1, day * cell + 1, cell - 2, cell - 2);

        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(4)), grid[day][hour] ? onPaint : offPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.version != version || old.cell != cell || old.on != on;
}

const motionFastGrid = Duration(milliseconds: 120);
