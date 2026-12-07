import 'package:flutter/services.dart';

/// What only the Android side knows or may do (our own Kotlin, no plugin packages). Starting and stopping the
/// node goes through the foreground service, never straight into Rust.
class NativeBridge {
  static const _channel = MethodChannel('com.runharvester.node/native');

  static Future<String> dataDir() async => (await _channel.invokeMethod<String>('dataDir'))!;

  static Future<void> start() => _channel.invokeMethod<void>('start');

  static Future<void> retry() => _channel.invokeMethod<void>('retry');

  static Future<void> stop() => _channel.invokeMethod<void>('stop');

  /// Whether the owner has the node switched on (the service may still be connecting).
  static Future<bool> running() async => (await _channel.invokeMethod<bool>('running'))!;

  /// When the current run began (epoch milliseconds), 0 when the node is off.
  static Future<int> startedAt() async => (await _channel.invokeMethod<int>('startedAt'))!;

  static Future<bool> notificationsAllowed() async => (await _channel.invokeMethod<bool>('notificationsAllowed'))!;

  /// Shows the system prompt the first time only; afterwards it just reports the state.
  static Future<bool> requestNotifications() async => (await _channel.invokeMethod<bool>('requestNotifications'))!;

  static Future<void> openNotificationSettings() => _channel.invokeMethod<void>('openNotificationSettings');

  static Future<bool> batteryExempt() async => (await _channel.invokeMethod<bool>('batteryExempt'))!;

  /// The "who can use this node?" step is shown once after the first sign-in.
  static Future<bool> modeSeen() async => (await _channel.invokeMethod<bool>('modeSeen'))!;

  static Future<void> setModeSeen() => _channel.invokeMethod<void>('setModeSeen');

  static Future<String> version() async => (await _channel.invokeMethod<String>('version'))!;

  /// Play In-App Updates: `none` (also off Google Play or on an API error), `available` or `downloaded`.
  static Future<String> checkUpdate() async => (await _channel.invokeMethod<String>('checkUpdate'))!;

  /// Completes with `true` once Play has downloaded the update and it waits for a restart.
  static Future<bool> downloadUpdate() async => (await _channel.invokeMethod<bool>('downloadUpdate'))!;

  /// Installs the downloaded update; Play restarts the app.
  static Future<void> installUpdate() => _channel.invokeMethod<void>('installUpdate');

  /// Shows the system dialog the first time only, or whenever [force] is set (Settings).
  static Future<bool> requestBatteryExemption({bool force = false}) async =>
      (await _channel.invokeMethod<bool>('requestBatteryExemption', {'force': force}))!;
}
