import 'dart:io' show Platform;

import 'package:app_links/app_links.dart';
import 'package:url_launcher/url_launcher.dart';

import 'native.dart';
import 'rust/api.dart' as rust;
import 'rust/api.dart';
import 'rust/signin.dart';

/// Where the Play In-App Update of this app stands. `none` also covers "not installed from Google Play".
enum AppUpdate { none, available, downloading, ready }

/// Everything the UI needs from the node and from Android. The app talks to this interface only, so the widgets run
/// in tests without the Rust library or a device.
abstract class NodeApi {
  Stream<NodeStatus> status();
  Stream<StatsView> stats();
  Future<StatsView> currentStats();
  Future<SettingsView> settings();
  Future<void> setLimits(LimitsView limits);
  Future<void> pauseFor(int seconds);
  Future<void> resume();
  Future<void> setAutostart(bool enabled);
  Future<void> rename(String name);
  Future<AccountView?> account();
  Future<List<AccessView>> listAccess();
  Future<void> invite(String account);
  Future<void> removeAccess(int userId);
  Future<ExitView> exitAddress();
  Future<void> signOut();
  Future<SignInStart> beginSignIn();
  Future<void> completeDeepLink(String uri);
  Future<void> finishLoopbackSignIn();
  Future<void> cancelSignIn();

  /// Links that open the app: the sign-in redirect.
  Stream<Uri> deepLinks();
  Future<void> openUrl(String url);

  // Android: the node runs in a foreground service, never straight from the UI.
  Future<void> startNode();
  Future<void> stopNode();

  /// Reconnects now without turning the node off and on.
  Future<void> retryNode();
  Future<bool> running();

  /// Epoch milliseconds the node's current run began, or 0 (the Android service keeps it, so it survives the UI).
  Future<int> startedAt();
  Future<bool> notificationsAllowed();
  Future<bool> requestNotifications();
  Future<void> openNotificationSettings();
  Future<bool> batteryExempt();
  Future<bool> requestBatteryExemption({bool force = false});
  Future<bool> modeSeen();
  Future<void> setModeSeen();
  Future<String> version();

  /// Asks Google Play whether a newer version of this app exists. Never needed on iOS.
  Future<AppUpdate> checkUpdate();

  /// Downloads the update in the background; `true` once it is ready to install.
  Future<bool> downloadUpdate();

  /// Restarts into the downloaded update.
  Future<void> installUpdate();

  /// iOS suspends sockets in the background, so the node stops when the app leaves the screen.
  bool get suspendsInBackground;
}

class RustNodeApi implements NodeApi {
  final _links = AppLinks();

  @override
  Stream<NodeStatus> status() => rust.statusStream();

  @override
  Stream<StatsView> stats() => rust.statsStream();

  @override
  Future<StatsView> currentStats() => rust.currentStats();

  @override
  Future<SettingsView> settings() => rust.settings();

  @override
  Future<void> setLimits(LimitsView limits) => rust.setLimits(limits: limits);

  @override
  Future<void> pauseFor(int seconds) => rust.pauseFor(seconds: seconds);

  @override
  Future<void> resume() => rust.resume();

  @override
  Future<void> setAutostart(bool enabled) => rust.setAutostart(enabled: enabled);

  @override
  Future<void> rename(String name) => rust.rename(name: name);

  @override
  Future<AccountView?> account() => rust.account();

  @override
  Future<List<AccessView>> listAccess() => rust.listAccess();

  @override
  Future<void> invite(String account) => rust.invite(account: account);

  @override
  Future<void> removeAccess(int userId) => rust.removeAccess(userId: userId);

  @override
  Future<ExitView> exitAddress() => rust.exitAddress();

  @override
  Future<void> signOut() => rust.signOut();

  @override
  Future<SignInStart> beginSignIn() => rust.beginSignIn();

  @override
  Future<void> completeDeepLink(String uri) => rust.completeDeepLink(uri: uri);

  @override
  Future<void> finishLoopbackSignIn() => rust.finishLoopbackSignIn();

  @override
  Future<void> cancelSignIn() => rust.cancelSignIn();

  @override
  Stream<Uri> deepLinks() => _links.uriLinkStream;

  // Custom Tabs on Android, SFSafariViewController on iOS.
  @override
  Future<void> openUrl(String url) async {
    if (!await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView)) {
      throw StateError('Could not open the browser');
    }
  }

  // iOS has no foreground service: the app runs the node itself while it is on screen, and has no
  // notification or battery-exemption prompts of the Android kind.
  bool _iosRunning = false;

  @override
  Future<void> startNode() async {
    if (!Platform.isIOS) return NativeBridge.start();

    _iosRunning = true;
    await rust.startNode();
  }

  @override
  Future<void> stopNode() async {
    if (!Platform.isIOS) return NativeBridge.stop();

    _iosRunning = false;
    await rust.stopNode();
  }

  @override
  Future<void> retryNode() async {
    if (!Platform.isIOS) return NativeBridge.retry();

    await rust.stopNode();
    await rust.startNode();
  }

  @override
  Future<bool> running() async => Platform.isIOS ? _iosRunning : NativeBridge.running();

  @override
  Future<int> startedAt() async => Platform.isIOS ? 0 : NativeBridge.startedAt();

  @override
  Future<bool> notificationsAllowed() async => Platform.isIOS ? true : NativeBridge.notificationsAllowed();

  @override
  Future<bool> requestNotifications() async => Platform.isIOS ? true : NativeBridge.requestNotifications();

  @override
  Future<void> openNotificationSettings() async {
    if (!Platform.isIOS) await NativeBridge.openNotificationSettings();
  }

  @override
  Future<bool> batteryExempt() async => Platform.isIOS ? true : NativeBridge.batteryExempt();

  @override
  Future<bool> requestBatteryExemption({bool force = false}) async =>
      Platform.isIOS ? true : NativeBridge.requestBatteryExemption(force: force);

  @override
  bool get suspendsInBackground => Platform.isIOS;

  @override
  Future<bool> modeSeen() => NativeBridge.modeSeen();

  @override
  Future<void> setModeSeen() => NativeBridge.setModeSeen();

  @override
  Future<String> version() => NativeBridge.version();

  @override
  Future<AppUpdate> checkUpdate() async {
    if (Platform.isIOS) return AppUpdate.none;

    return switch (await NativeBridge.checkUpdate()) {
      'available' => AppUpdate.available,
      'downloaded' => AppUpdate.ready,
      _ => AppUpdate.none,
    };
  }

  @override
  Future<bool> downloadUpdate() => NativeBridge.downloadUpdate();

  @override
  Future<void> installUpdate() => NativeBridge.installUpdate();
}
