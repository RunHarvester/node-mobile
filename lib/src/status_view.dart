import '../l10n/app_localizations.dart';
import 'rust/api.dart';

enum Tone { idle, live, warn, err }

enum Motion { still, pulse, spin }

enum StatusAction { resumeNow, retryNow, signInAgain, turnOn }

/// What the home screen shows for a node state: always a title plus a reason, never colour alone.
/// A port of `crates/rh-node-app/src/view_model/status.rs` without the desktop updater.
class StatusView {
  const StatusView({
    required this.title,
    required this.reason,
    required this.tone,
    this.motion = Motion.still,
    this.switchOn = true,
    this.switchEnabled = true,
    this.live = false,
    this.action,
  });

  final String title, reason;
  final Tone tone;
  final Motion motion;

  /// The owner's intent shown by the big switch.
  final bool switchOn, switchEnabled;

  /// Traffic can flow: the switch is filled and the activity counters are live.
  final bool live;
  final StatusAction? action;
}

/// `enabled` is the switch position the app keeps; terminal states win over it because the owner must act.
StatusView statusView(AppStrings s, NodeStatus status, {required bool enabled, required DateTime now}) {
  StatusView view(
    String title,
    String reason,
    Tone tone, {
    Motion motion = Motion.still,
    bool on = true,
    bool switchEnabled = true,
    bool live = false,
    StatusAction? action,
  }) => StatusView(
    title: title,
    reason: reason,
    tone: tone,
    motion: motion,
    switchOn: on,
    switchEnabled: switchEnabled,
    live: live,
    action: action,
  );

  switch (status.kind) {
    case StatusKind.signedOut:
      return view(s.stateSignedOut, s.reasonSignedOut, Tone.idle,
          on: false, switchEnabled: false, action: StatusAction.signInAgain);
    case StatusKind.accessRevoked:
      return view(s.stateRevoked, s.reasonRevoked, Tone.err,
          on: false, switchEnabled: false, action: StatusAction.signInAgain);
    case StatusKind.updateRequired:
      return view(s.stateUpdateRequired, s.reasonUpdateRequired, Tone.warn,
          motion: Motion.spin, on: false, switchEnabled: false);
    // The loop ended, the service turned itself off: "Turn on" starts it again.
    case StatusKind.replaced:
      return view(s.stateReplaced, s.reasonReplaced, Tone.idle, on: false, action: StatusAction.turnOn);
    default:
  }

  if (!enabled) return view(s.stateOff, s.reasonOff, Tone.idle, on: false);

  switch (status.kind) {
    case StatusKind.connecting:
      return view(s.stateConnecting, s.reasonConnecting, Tone.warn, motion: Motion.spin);
    case StatusKind.onlinePrivate:
      return view(s.stateOnline, s.reasonOnlinePrivate, Tone.live, motion: Motion.pulse, live: true);
    case StatusKind.paused:
      final manual = status.pause == PauseKind.manual;

      return view(s.statePaused, _pauseReason(s, status), Tone.idle,
          action: manual ? StatusAction.resumeNow : null);
    case StatusKind.gatewayUnreachable:
      final retryAt = DateTime.fromMillisecondsSinceEpoch(status.retryAtUnixMs ?? 0);
      final seconds = retryAt.difference(now).inSeconds;

      return view(s.stateUnreachable, s.reasonUnreachable(seconds < 0 ? 0 : seconds, status.attempt), Tone.err,
          motion: Motion.spin, action: StatusAction.retryNow);
    default:
      return view(s.stateOff, s.reasonOff, Tone.idle, on: false);
  }
}

String _pauseReason(AppStrings s, NodeStatus status) => switch (status.pause) {
  PauseKind.manual => s.reasonPausedManual(_clock(status.pauseUntilUnixMs ?? 0)),
  PauseKind.battery => s.reasonPausedBattery,
  PauseKind.metered => s.reasonPausedMetered,
  PauseKind.schedule => s.reasonPausedSchedule,
  PauseKind.dailyLimit => s.reasonPausedDailyLimit,
  PauseKind.monthlyLimit => s.reasonPausedMonthlyLimit,
  null => '',
};

String _clock(int unixMs) {
  final time = DateTime.fromMillisecondsSinceEpoch(unixMs);

  return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

String actionLabel(AppStrings s, StatusAction action) => switch (action) {
  StatusAction.resumeNow => s.actionResumeNow,
  StatusAction.retryNow => s.actionRetryNow,
  StatusAction.signInAgain => s.actionSignInAgain,
  StatusAction.turnOn => s.actionTurnOn,
};
