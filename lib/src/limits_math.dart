import 'dart:typed_data';

import '../l10n/app_localizations.dart';
import 'format.dart';
import 'rust/api.dart';

const hoursPerDay = 24;
const daysPerWeek = 7;
const minutesPerDay = 24 * 60;

const speedPresetsMbit = [1, 2, 5, 10, 20, 50, 100];
const capPresetsGb = [1, 2, 5, 10, 20, 50, 100];

List<int> speedPresets() => [for (final m in speedPresetsMbit) m * bytesPerMegabitPerSec];

List<int> capPresets() => [for (final g in capPresetsGb) g * bytesPerGigabyte];

/// Slider stops: every preset, then "no limit" as the last stop.
int stopCount(List<int> presets) => presets.length + 1;

/// The stop for a stored limit; a value between presets shows at the nearest preset below it.
int stopFor(int? current, List<int> presets) {
  if (current == null) return presets.length;

  final index = presets.lastIndexWhere((preset) => preset <= current);

  return index < 0 ? 0 : index;
}

int? limitAt(int stop, List<int> presets) => stop < presets.length ? presets[stop] : null;

/// Monday first, like the grid rows.
typedef WeekGrid = List<List<bool>>;

WeekGrid emptyGrid({bool on = false}) => List.generate(daysPerWeek, (_) => List.filled(hoursPerDay, on));

bool _contains(ScheduleView window, int weekday, int minute) {
  bool on(int day) => window.days.isEmpty || window.days.contains(day);

  if (window.startMinute < window.endMinute) {
    return on(weekday) && window.startMinute <= minute && minute < window.endMinute;
  }

  return (on(weekday) && minute >= window.startMinute) ||
      (on((weekday + 6) % daysPerWeek) && minute < window.endMinute);
}

/// An empty schedule means "always", so it shows as every hour on.
WeekGrid gridFromSchedule(List<ScheduleView> schedule) {
  if (schedule.isEmpty) return emptyGrid(on: true);

  return [
    for (var day = 0; day < daysPerWeek; day++)
      [for (var hour = 0; hour < hoursPerDay; hour++) schedule.any((w) => _contains(w, day, hour * 60))],
  ];
}

/// One window per run of hours per day. `null` when no hour is on: the core has no "never" schedule.
List<ScheduleView>? scheduleFromGrid(WeekGrid grid) {
  final cells = grid.expand((row) => row);

  if (cells.every((on) => on)) return const [];
  if (!cells.any((on) => on)) return null;

  final windows = <ScheduleView>[];

  for (var day = 0; day < daysPerWeek; day++) {
    var hour = 0;

    while (hour < hoursPerDay) {
      if (!grid[day][hour]) {
        hour++;
        continue;
      }

      final start = hour;

      while (hour < hoursPerDay && grid[day][hour]) {
        hour++;
      }

      // 24:00 is written as 00:00; `end <= start` reads as "until midnight".
      windows.add(ScheduleView(days: Uint8List.fromList([day]), startMinute: start * 60, endMinute: (hour % hoursPerDay) * 60));
    }
  }

  return windows;
}

/// One line for the home screen: "20 Mbit/s · 10 GB a day · on a schedule", or "None".
String limitsSummary(AppStrings s, LimitsView limits) {
  final parts = [
    if (limits.maxBytesPerSec != null) formatSpeedLimit(limits.maxBytesPerSec!),
    if (limits.dailyCapBytes != null) s.perDay(formatBytes(limits.dailyCapBytes!)),
    if (limits.schedule.isNotEmpty) s.limitsOnSchedule,
  ];

  return parts.isEmpty ? s.limitsNone : parts.join(' · ');
}
