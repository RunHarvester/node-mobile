// Visual check of every screen on a device without signing in to a real account:
//   flutter build apk --debug --target-platform android-x64 -t test/preview_main.dart
// The scene is read from files/scene.txt in the app's folder (write it with `adb shell run-as`), default "online".
// The node is the in-memory fake with some demo traffic; nothing here ships in the app.
// Scenes: online (default), off, paused_manual, paused_battery, connecting, unreachable, revoked, update, hints,
// mode, signed_out, app_update (the Play update banner: Update, then Restart to update after two seconds).
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:runharvester_node/src/app.dart';
import 'package:runharvester_node/src/node_api.dart';
import 'package:runharvester_node/src/rust/api.dart';

import 'fake_node_api.dart';

String readScene() {
  // A release build is not debuggable (no run-as), so the scene may also be pushed to /data/local/tmp.
  for (final path in ['/data/local/tmp/scene.txt', '/data/user/0/com.runharvester.node/files/scene.txt']) {
    try {
      return File(path).readAsStringSync().trim();
    } catch (_) {}
  }

  return 'online';
}

final scene = readScene();

NodeStatus sceneStatus() => switch (scene) {
  'paused_manual' => NodeStatus(
    kind: StatusKind.paused,
    pause: PauseKind.manual,
    pauseUntilUnixMs: DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch,
    attempt: 0,
  ),
  'paused_battery' => status(StatusKind.paused, pause: PauseKind.battery),
  'connecting' => status(StatusKind.connecting),
  'unreachable' => NodeStatus(
    kind: StatusKind.gatewayUnreachable,
    attempt: 3,
    retryAtUnixMs: DateTime.now().add(const Duration(seconds: 42)).millisecondsSinceEpoch,
  ),
  'revoked' => status(StatusKind.accessRevoked),
  'update' => status(StatusKind.updateRequired),
  'signed_out' => status(StatusKind.signedOut),
  'mode' => status(StatusKind.connecting),
  _ => status(StatusKind.onlinePrivate),
};

class DemoApi extends FakeNodeApi {
  DemoApi() : super(modeSeenAlready: scene != 'mode') {
    isRunning = scene != 'off';
    Timer(const Duration(milliseconds: 600), () => statuses.add(sceneStatus()));

    final random = Random(3);

    Timer.periodic(const Duration(milliseconds: 500), (_) {
      final hourly = Uint64List(24);

      for (var h = 0; h <= 13; h++) {
        hourly[h] = h % 5 == 0 ? 0 : 20000000 + random.nextInt(180000000);
      }

      statsController.add(
        StatsView(
          speedUpBytesPerSec: 20000 + random.nextInt(60000),
          speedDownBytesPerSec: 200000 + random.nextInt(900000),
          bytesTodayUp: 380000000,
          bytesTodayDown: 2400000000,
          sessionsToday: 312,
          activeSessions: 4,
          hourlyBytes: hourly,
          lastSessionAt: '2026-11-21T13:41:00',
        ),
      );
    });
  }

  @override
  Future<AppUpdate> checkUpdate() async => scene == 'app_update' ? AppUpdate.available : AppUpdate.none;

  @override
  Future<bool> downloadUpdate() => Future.delayed(const Duration(seconds: 2), () => true);

  @override
  Future<bool> notificationsAllowed() async => scene != 'hints';

  @override
  Future<bool> batteryExempt() async => scene != 'hints';

  @override
  Future<int> startedAt() async => DateTime.now().subtract(const Duration(hours: 2, minutes: 14)).millisecondsSinceEpoch;

  @override
  Future<SettingsView> settings() async => SettingsView(
    nodeName: 'Pixel 8',
    autostart: true,
    limits: LimitsView(
      maxBytesPerSec: 2500000,
      dailyCapBytes: 10000000000,
      schedule: const [],
      pauseOnBattery: true,
      pauseOnMetered: true,
      uploadLimitMbps: 20,
      allowUdp: true,
      allowLocalNetwork: false,
    ),
  );

  @override
  Future<List<AccessView>> listAccess() async => [
    AccessView(userId: 41, emailMasked: 'a***e@example.com', active: true),
    AccessView(userId: 52, emailMasked: 'm***@example.com', active: false),
  ];
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(NodeApp(api: DemoApi()));
}
