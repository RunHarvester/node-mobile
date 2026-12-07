import 'dart:async';

import 'package:flutter/widgets.dart';

import 'node_api.dart';
import 'rust/api.dart';

/// One sample per stats update (about every 500 ms) keeps this many points: the live chart's window.
const liveSamples = 60;

/// Ticks with every stats update. Only the screens that show live numbers listen, so the rest are not rebuilt twice a second.
class StatsFeed extends ChangeNotifier {
  void ping() => notifyListeners();
}

/// Everything the screens show, in one place. State that lives in Rust arrives as streams; the rest is fetched when
/// it can have changed. Stats are only subscribed while the app is on screen: the node keeps working in the
/// foreground service either way.
class NodeModel extends ChangeNotifier with WidgetsBindingObserver {
  NodeModel(this.api);

  final NodeApi api;
  final statsFeed = StatsFeed();

  NodeStatus? status;
  StatsView? stats;
  final List<int> liveDown = [], liveUp = [];
  SettingsView? settings;
  AccountView? account;
  ExitView? exit;
  bool exitFailed = false;
  DateTime? onlineSince;

  /// The owner's switch: the foreground service is meant to run.
  bool enabled = false;
  bool notificationsAllowed = true;
  bool batteryExempt = true;

  /// A start is asking for permissions: the hints about them would flash up under the system dialogs.
  bool starting = false;

  /// The tab on screen; Home's rows (Limits, Access) open theirs.
  int tabIndex = 0;

  void selectTab(int index) {
    if (index == tabIndex) return;

    tabIndex = index;
    notifyListeners();
  }

  /// The Play update banner; stays `none` off Google Play and on any error, so nothing is shown or said.
  AppUpdate appUpdate = AppUpdate.none;

  /// `null` until read; the mode step is shown once after the first sign-in.
  bool? modeSeen;

  StreamSubscription<NodeStatus>? _statusSub;
  StreamSubscription<StatsView>? _statsSub;
  bool _disposed = false;

  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    _statusSub = api.status().listen(_onStatus);
    _subscribeStats();
    modeSeen = await api.modeSeen();
    await refreshAndroid();
    await _recoverService();
    notifyListeners();
    unawaited(checkUpdate());
  }

  Future<void> checkUpdate() async {
    try {
      appUpdate = await api.checkUpdate();
    } catch (_) {
      appUpdate = AppUpdate.none;
    }

    notifyListeners();
  }

  /// The owner agreed in Play's dialog; the banner follows the download. A refusal or a failure brings the button back.
  Future<void> downloadUpdate() async {
    appUpdate = AppUpdate.downloading;
    notifyListeners();

    var ready = false;

    try {
      ready = await api.downloadUpdate();
    } catch (_) {
      // Back to "available": the button asks again.
    }

    appUpdate = ready ? AppUpdate.ready : AppUpdate.available;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _statusSub?.cancel();
    _statsSub?.cancel();
    statsFeed.dispose();
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _subscribeStats();
      refreshAndroid().then((_) => _recoverService());
      // The owner's switch survives the trip to the background: come back online if it was on.
      if (api.suspendsInBackground && enabled) api.startNode();
    } else {
      _statsSub?.cancel();
      _statsSub = null;
      if (api.suspendsInBackground && enabled) api.stopNode();
    }
  }

  void _subscribeStats() {
    _statsSub ??= api.stats().listen((value) {
      stats = value;
      _push(liveDown, value.speedDownBytesPerSec);
      _push(liveUp, value.speedUpBytesPerSec);
      statsFeed.ping();
    });
  }

  static void _push(List<int> samples, int value) {
    samples.add(value);

    if (samples.length > liveSamples) samples.removeAt(0);
  }

  Future<void> _onStatus(NodeStatus next) async {
    final signedIn = status != null && status!.kind != StatusKind.signedOut;
    final becameSignedOut = next.kind == StatusKind.signedOut;

    status = next;
    // iOS has no service to remember when the run began, so count here.
    if (api.suspendsInBackground) {
      if (next.kind == StatusKind.onlinePrivate || next.kind == StatusKind.paused) {
        onlineSince ??= DateTime.now();
      } else {
        onlineSince = null;
      }
    }
    notifyListeners();

    if (becameSignedOut) {
      account = null;
      exit = null;
      settings = null;
      enabled = false;
      return;
    }

    // The e-mail comes from the gateway config, so it appears only once the node has connected.
    if (!signedIn || settings == null || (account == null && next.kind == StatusKind.onlinePrivate)) await refreshProfile();

    if (next.kind == StatusKind.onlinePrivate && exit == null) unawaited(_loadExit());
    if (next.kind != StatusKind.onlinePrivate && next.kind != StatusKind.connecting) exit = null;

    // The service can stop on its own (a terminal state); keep the switch honest. On iOS the switch is only ours.
    if (!api.suspendsInBackground) enabled = await api.running();
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    try {
      settings = await api.settings();
      account = await api.account();
    } catch (_) {
      // Shown as missing data; the next state change retries.
    }

    notifyListeners();
  }

  Future<void> reloadSettings() async {
    settings = await api.settings();
    notifyListeners();
  }

  Future<void> _loadExit() async {
    try {
      exit = await api.exitAddress();
      exitFailed = false;
    } catch (_) {
      exitFailed = true;
    }

    notifyListeners();
  }

  Future<void> refreshAndroid() async {
    if (!api.suspendsInBackground) {
      enabled = await api.running();

      final started = await api.startedAt();

      onlineSince = started > 0 ? DateTime.fromMillisecondsSinceEpoch(started) : null;
    }

    notificationsAllowed = await api.notificationsAllowed();
    batteryExempt = await api.batteryExempt();
    notifyListeners();
  }

  /// The owner's switch is on but the foreground service is gone (the app was reinstalled, force-stopped or killed by the
  /// system): the screen would say "Connecting…" for ever. Starting is idempotent, so just ask again.
  Future<void> _recoverService() async {
    if (enabled && !starting && !api.suspendsInBackground) await api.startNode();
  }

  /// The switch. Starting asks for notifications and the battery exemption once each.
  Future<void> toggle() async {
    if (enabled) {
      enabled = false;
      notifyListeners();
      await api.stopNode();
      return;
    }

    await turnOn();
  }

  /// Starts the node whatever the switch says (the action after `Replaced`, where the loop has ended).
  Future<void> turnOn() async {
    enabled = true;
    starting = true;
    notifyListeners();
    await api.requestNotifications();
    await api.startNode();
    await api.requestBatteryExemption();
    starting = false;
    await refreshAndroid();
  }

  Future<void> retryNow() => api.retryNode();

  Future<void> markModeSeen() async {
    await api.setModeSeen();
    modeSeen = true;
    notifyListeners();
  }

  Future<void> signOut() async {
    await api.stopNode();
    await api.signOut();
  }
}

/// Gives the widgets the model without a state-management package.
class ModelScope extends InheritedNotifier<NodeModel> {
  const ModelScope({super.key, required NodeModel model, required super.child}) : super(notifier: model);

  static NodeModel of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ModelScope>()!.notifier!;
}
