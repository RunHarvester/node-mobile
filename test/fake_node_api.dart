import 'dart:async';
import 'dart:typed_data';

import 'package:runharvester_node/src/node_api.dart';
import 'package:runharvester_node/src/rust/api.dart';
import 'package:runharvester_node/src/rust/signin.dart';

NodeStatus status(StatusKind kind, {PauseKind? pause}) => NodeStatus(
  kind: kind,
  pause: pause,
  attempt: 0,
);

StatsView emptyStats() => StatsView(
  speedUpBytesPerSec: 0,
  speedDownBytesPerSec: 0,
  bytesTodayUp: 0,
  bytesTodayDown: 0,
  sessionsToday: 0,
  activeSessions: 0,
  hourlyBytes: Uint64List(24),
);

LimitsView defaultLimits() =>
    LimitsView(
      schedule: const [],
      pauseOnBattery: true,
      pauseOnMetered: true,
      uploadLimitMbps: 20,
      allowUdp: true,
      allowLocalNetwork: false,
    );

/// A node that lives in memory: tests push states through [statuses] and read what the UI asked for.
class FakeNodeApi implements NodeApi {
  FakeNodeApi({this.modeSeenAlready = true});

  final statuses = StreamController<NodeStatus>.broadcast();
  final statsController = StreamController<StatsView>.broadcast();
  bool modeSeenAlready;
  bool isRunning = true;
  final calls = <String>[];

  /// What Google Play reports; [updateCheckFails] is an API error, [updateDownload] is the download in flight.
  AppUpdate update = AppUpdate.none;
  bool updateCheckFails = false;
  final updateDownload = Completer<bool>();

  /// With [loopback], every sign-in waits for its own entry here, like the listener in Rust.
  bool loopback = false;
  final loopbackWaits = <Completer<void>>[];

  @override
  Stream<NodeStatus> status() => statuses.stream;

  @override
  Stream<StatsView> stats() => statsController.stream;

  @override
  Future<StatsView> currentStats() async => emptyStats();

  @override
  Future<SettingsView> settings() async => SettingsView(autostart: false, limits: defaultLimits());

  @override
  Future<void> setLimits(LimitsView limits) async => calls.add('setLimits');

  @override
  Future<void> pauseFor(int seconds) async => calls.add('pauseFor');

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<void> setAutostart(bool enabled) async => calls.add('setAutostart:$enabled');

  @override
  Future<void> rename(String name) async => calls.add('rename:$name');

  @override
  Future<AccountView?> account() async => AccountView(userId: 7, email: 'owner@example.test');

  @override
  Future<List<AccessView>> listAccess() async => [];

  @override
  Future<ExitView> exitAddress() async => ExitView(ip: '203.0.113.7', country: 'HU');

  @override
  Future<void> signOut() async => calls.add('signOut');

  @override
  Future<SignInStart> beginSignIn() async => SignInStart(url: 'https://app.example.test/node/authorize', mode: loopback ? SignInMode.loopback : SignInMode.deepLink);

  @override
  Future<void> completeDeepLink(String uri) async => calls.add('completeDeepLink');

  @override
  Future<void> finishLoopbackSignIn() {
    calls.add('finishLoopback');
    loopbackWaits.add(Completer<void>());
    return loopbackWaits.last.future;
  }

  @override
  Future<void> cancelSignIn() async => calls.add('cancelSignIn');

  @override
  Stream<Uri> deepLinks() => const Stream.empty();

  @override
  Future<void> openUrl(String url) async => calls.add('open:$url');

  @override
  Future<void> startNode() async {
    isRunning = true;
    calls.add('startNode');
  }

  @override
  Future<void> stopNode() async {
    isRunning = false;
    calls.add('stopNode');
  }

  @override
  Future<void> retryNode() async => calls.add('retryNode');

  @override
  Future<bool> running() async => isRunning;

  @override
  Future<int> startedAt() async => 0;

  @override
  Future<bool> notificationsAllowed() async => true;

  @override
  Future<bool> requestNotifications() async => true;

  @override
  Future<void> openNotificationSettings() async {}

  @override
  Future<bool> batteryExempt() async => true;

  @override
  Future<bool> requestBatteryExemption({bool force = false}) async => true;

  @override
  Future<bool> modeSeen() async => modeSeenAlready;

  @override
  Future<void> setModeSeen() async => modeSeenAlready = true;

  @override
  Future<String> version() async => '1.0.0';

  @override
  Future<AppUpdate> checkUpdate() async => updateCheckFails ? throw StateError('Play unavailable') : update;

  @override
  Future<bool> downloadUpdate() {
    calls.add('downloadUpdate');
    return updateDownload.future;
  }

  @override
  Future<void> installUpdate() async => calls.add('installUpdate');

  @override
  bool get suspendsInBackground => false;
}
