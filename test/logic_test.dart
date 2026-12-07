import 'package:flutter_test/flutter_test.dart';
import 'package:runharvester_node/l10n/app_localizations_en.dart';
import 'package:runharvester_node/src/format.dart';
import 'package:runharvester_node/src/limits_math.dart';
import 'package:runharvester_node/src/rust/api.dart';
import 'package:runharvester_node/src/status_view.dart';

import 'fake_node_api.dart';

void main() {
  final s = AppStringsEn();
  final now = DateTime(2026, 11, 21, 12);

  test('formats volumes and speeds like the desktop app', () {
    expect(formatBytes(950), '950 B');
    expect(formatBytes(1800000000), '1.8 GB');
    expect(formatBytes(140000000), '140 MB');
    expect(formatMegabits(525000), '4.2');
    expect(formatSpeedLimit(10 * bytesPerMegabitPerSec), '10 Mbit/s');
    expect(formatDuration(2 * 3600 + 14 * 60), '2 h 14 min');
    expect(formatAgo(5 * 60), '5 min ago');
  });

  test('slider stops cover the presets and no limit', () {
    final presets = speedPresets();

    expect(stopCount(presets), 8);
    expect(stopFor(null, presets), 7);
    expect(limitAt(7, presets), isNull);
    expect(stopFor(10 * bytesPerMegabitPerSec, presets), 3);
    expect(stopFor(10 * bytesPerMegabitPerSec + 1, presets), 3);
    expect(stopFor(1, presets), 0);
  });

  test('the schedule grid round-trips through windows', () {
    expect(scheduleFromGrid(gridFromSchedule(const [])), isEmpty);
    expect(scheduleFromGrid(emptyGrid()), isNull);

    final grid = emptyGrid();

    for (var day = 0; day < 5; day++) {
      for (var hour = 9; hour < 18; hour++) {
        grid[day][hour] = true;
      }
    }

    for (var hour = 22; hour < 24; hour++) {
      grid[5][hour] = true;
    }

    final windows = scheduleFromGrid(grid)!;

    expect(windows.length, 6);
    expect(windows.last.endMinute, 0);
    expect(gridFromSchedule(windows), grid);
  });

  test('every state has a title and a reason; manual pause offers a resume', () {
    final online = statusView(s, status(StatusKind.onlinePrivate), enabled: true, now: now);

    expect((online.title, online.live, online.tone), ('Sharing', true, Tone.live));

    final off = statusView(s, status(StatusKind.onlinePrivate), enabled: false, now: now);

    expect((off.title, off.switchOn), ('Not sharing', false));

    final manual = statusView(s, status(StatusKind.paused, pause: PauseKind.manual), enabled: true, now: now);

    expect(manual.action, StatusAction.resumeNow);

    final battery = statusView(s, status(StatusKind.paused, pause: PauseKind.battery), enabled: true, now: now);

    expect(battery.reason, s.reasonPausedBattery);
    expect(battery.action, isNull);

    final revoked = statusView(s, status(StatusKind.accessRevoked), enabled: true, now: now);

    expect((revoked.action, revoked.switchEnabled), (StatusAction.signInAgain, false));

    // No update button: the app is updated through the store.
    final update = statusView(s, status(StatusKind.updateRequired), enabled: true, now: now);

    expect((update.action, update.reason), (null, s.reasonUpdateRequired));

    final unreachable = statusView(
      s,
      NodeStatus(
        kind: StatusKind.gatewayUnreachable,
        attempt: 3,
        retryAtUnixMs: now.add(const Duration(seconds: 12)).millisecondsSinceEpoch,
      ),
      enabled: true,
      now: now,
    );

    expect(unreachable.reason, s.reasonUnreachable(12, 3));
    expect(unreachable.action, StatusAction.retryNow);
  });
}
