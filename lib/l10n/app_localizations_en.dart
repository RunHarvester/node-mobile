// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppStringsEn extends AppStrings {
  AppStringsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'RunHarvester Node';

  @override
  String get stateSignedOut => 'Signed out';

  @override
  String get reasonSignedOut => 'Sign in to use this phone as your own proxy.';

  @override
  String get stateOff => 'Not sharing';

  @override
  String get reasonOff => 'Nothing goes through this phone.';

  @override
  String get stateConnecting => 'Connecting…';

  @override
  String get reasonConnecting => 'Opening a secure tunnel to RunHarvester.';

  @override
  String get stateOnline => 'Sharing';

  @override
  String get reasonOnlinePrivate =>
      'Your RunHarvester jobs reach websites through this phone.';

  @override
  String get statePaused => 'Paused';

  @override
  String get reasonPausedBattery => 'Not charging. Resumes when plugged in.';

  @override
  String get reasonPausedMetered => 'Mobile data in use. Resumes on Wi-Fi.';

  @override
  String get reasonPausedSchedule =>
      'Outside your schedule. Resumes when the next window starts.';

  @override
  String get reasonPausedDailyLimit =>
      'Daily data cap reached. Resumes at midnight.';

  @override
  String get reasonPausedMonthlyLimit =>
      'Monthly data volume reached. Resumes next month.';

  @override
  String get stateUnreachable => 'Can’t reach RunHarvester';

  @override
  String get stateRevoked => 'Access revoked';

  @override
  String get reasonRevoked =>
      'This node was disconnected from your account on runharvester.com.';

  @override
  String get stateUpdateRequired => 'Update required';

  @override
  String get reasonUpdateRequired =>
      'This version can no longer connect. Update the app to keep sharing.';

  @override
  String get stateReplaced => 'Stopped';

  @override
  String get reasonReplaced =>
      'This node connected from another place. Turn it on to take it back.';

  @override
  String reasonPausedManual(String resumeAt) {
    return 'You paused the node. It resumes at $resumeAt.';
  }

  @override
  String reasonUnreachable(int seconds, int attempt) {
    return 'Check your internet connection. Retrying in $seconds s (attempt $attempt).';
  }

  @override
  String get actionResumeNow => 'Resume now';

  @override
  String get actionRetryNow => 'Retry now';

  @override
  String get actionSignInAgain => 'Sign in again';

  @override
  String get actionTurnOn => 'Start sharing';

  @override
  String get actionTurnOff => 'Stop sharing';

  @override
  String get accountUnknown => 'Signed in';

  @override
  String get modeOnlyMe => 'Private';

  @override
  String get factExit => 'Websites see';

  @override
  String get factExitHint =>
      'The address and country websites see when traffic leaves through this phone.';

  @override
  String get factChecking => 'Checking…';

  @override
  String get factAccess => 'Access';

  @override
  String get factSharingFor => 'Sharing for';

  @override
  String get factLastConnection => 'Last connection';

  @override
  String get factLimits => 'Limits';

  @override
  String get factNoneToday => 'None today';

  @override
  String get factNotSharing => '—';

  @override
  String get limitsNone => 'None';

  @override
  String get limitsNotSet => 'No limit set';

  @override
  String get limitsOnSchedule => 'on a schedule';

  @override
  String get trafficTitle => 'Today';

  @override
  String get trafficSpeed => 'Speed now';

  @override
  String get trafficToday => 'Traffic today';

  @override
  String get trafficThisHour => 'This hour';

  @override
  String get trafficConnections => 'Connections';

  @override
  String atClock(String time) {
    return 'at $time';
  }

  @override
  String speedPair(String down, String up) {
    return '↓ $down  ↑ $up Mbit/s';
  }

  @override
  String connections(int now, int today) {
    return '$now now · $today today';
  }

  @override
  String perDay(String volume) {
    return '$volume a day';
  }

  @override
  String get nodeNamePlaceholder => 'Node name';

  @override
  String get routeThisPhone => 'This phone';

  @override
  String get routeRunHarvester => 'RunHarvester';

  @override
  String get routeWebsites => 'Websites';

  @override
  String get tabHome => 'Home';

  @override
  String get tabActivity => 'Activity';

  @override
  String get tabAccess => 'Access';

  @override
  String get tabLimits => 'Limits';

  @override
  String get download => 'Download';

  @override
  String get upload => 'Upload';

  @override
  String get rateUnit => 'Mbit/s';

  @override
  String get noTraffic => 'No traffic right now';

  @override
  String get today => 'Traffic today';

  @override
  String get openSessions => 'Connections now';

  @override
  String get sessionsToday => 'Connections today';

  @override
  String sessionsTodayCount(int count) {
    return '$count today';
  }

  @override
  String get hourlyTitle => 'Traffic today by hour';

  @override
  String get hourlyEmpty => 'No traffic yet today';

  @override
  String get hourlyEmptyHint =>
      'Add this node to a proxy profile on runharvester.com and send a job through it.';

  @override
  String get openProxyProfiles => 'Open proxy profiles';

  @override
  String get chartStart => '30 s ago';

  @override
  String get chartEnd => 'now';

  @override
  String chartScale(String topMegabits) {
    return '$topMegabits Mbit/s';
  }

  @override
  String hourlyMax(String volume) {
    return 'Busiest hour: $volume';
  }

  @override
  String ofCapToday(String cap) {
    return 'Traffic today, of $cap';
  }

  @override
  String get accessTitle => 'People with access';

  @override
  String get accessNote => 'Private use is free for everyone listed';

  @override
  String get accessYou => 'You';

  @override
  String get accessOwner => 'owner';

  @override
  String get accessActive => 'accepted';

  @override
  String get accessPending => 'waiting';

  @override
  String get accessPendingInvitation => 'Pending invitation';

  @override
  String get accessLoadFailed => 'Couldn’t load who has access';

  @override
  String get accessEmpty => 'Nobody else can use this node yet.';

  @override
  String get accessLoading => 'Loading…';

  @override
  String get accessOffline => 'Sign in to see who can use this node.';

  @override
  String get accessInvite => 'Invite';

  @override
  String get accessInviteHint => 'E-mail or account ID';

  @override
  String get accessRemove => 'Remove access';

  @override
  String accessAccount(int userId) {
    return 'Account $userId';
  }

  @override
  String accessId(int userId) {
    return 'ID $userId';
  }

  @override
  String get limitsTitle => 'Your limits';

  @override
  String get limitsNote => 'Apply to all traffic through this node';

  @override
  String get limitSpeed => 'Speed limit';

  @override
  String get limitDailyCap => 'Daily data cap';

  @override
  String get limitNone => 'No limit';

  @override
  String get limitSchedule => 'Schedule';

  @override
  String get limitScheduleHint =>
      'Tap the hours when this node may carry traffic. All hours on means always.';

  @override
  String get limitBattery => 'Only while charging';

  @override
  String get limitBatteryHint =>
      'No traffic on battery power, so it doesn’t drain.';

  @override
  String get limitMetered => 'Only on Wi-Fi';

  @override
  String get limitMeteredHint =>
      'No traffic on mobile data or any connection Android marks as metered.';

  @override
  String get limitUdp => 'Allow UDP';

  @override
  String get limitUdpHint =>
      'Lets browsers use QUIC (HTTP/3) through this phone. Off, they fall back to TCP.';

  @override
  String limitsFailed(String error) {
    return 'Couldn’t save limits: $error';
  }

  @override
  String get weekdayMon => 'Mon';

  @override
  String get weekdayTue => 'Tue';

  @override
  String get weekdayWed => 'Wed';

  @override
  String get weekdayThu => 'Thu';

  @override
  String get weekdayFri => 'Fri';

  @override
  String get weekdaySat => 'Sat';

  @override
  String get weekdaySun => 'Sun';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAutostart => 'Start after reboot';

  @override
  String get settingsAutostartHint => 'Starts sharing when the phone boots';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsBattery => 'Background activity';

  @override
  String get menuOpenSite => 'Open runharvester.com';

  @override
  String get menuSignOut => 'Sign out';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutText =>
      'Uses this phone as your own exit for RunHarvester jobs. It opens no inbound port and never records which sites were visited.';

  @override
  String get aboutVersion => 'Version';

  @override
  String get aboutPlatform => 'Platform';

  @override
  String get aboutDeveloper => 'Developer';

  @override
  String get aboutDeveloperName => 'RunHarvester';

  @override
  String get aboutWebsite => 'Website';

  @override
  String get aboutSupport => 'Support';

  @override
  String get aboutLicense => 'License';

  @override
  String get aboutLicenseName => 'GPL-3.0-or-later';

  @override
  String get aboutClose => 'Close';

  @override
  String get aboutCopyright => '© 2026 Isentró Kft.';

  @override
  String get hintNotificationsOff =>
      'Notifications are off. The node keeps running, but you won’t see its status in the shade.';

  @override
  String get hintBatteryOptimization =>
      'Android may stop the node to save battery. Allow it to run in the background.';

  @override
  String get hintOpenSettings => 'Open settings';

  @override
  String get hintDismiss => 'Not now';

  @override
  String get updateAvailable => 'Update available';

  @override
  String get updateInstall => 'Update';

  @override
  String get updateDownloading => 'Downloading the update…';

  @override
  String get updateReady => 'The update is ready.';

  @override
  String get updateRestart => 'Restart to update';

  @override
  String get signInTitle => 'Use this phone as your own proxy';

  @override
  String get signInText =>
      'Sign in with your RunHarvester account. Your browser opens a page that shows exactly what this app is allowed to do.';

  @override
  String get signInButton => 'Sign in with browser';

  @override
  String get signInWaiting => 'Waiting for the browser…';

  @override
  String get signInWaitingText =>
      'Approve the sign-in in your browser, then come back here.';

  @override
  String get signInCancel => 'Cancel';

  @override
  String get signInCopyLink => 'Copy link';

  @override
  String get signInLinkCopied => 'Link copied';

  @override
  String signInFailed(String error) {
    return 'Sign-in failed: $error';
  }

  @override
  String get modeTitle => 'Who can use this node?';

  @override
  String get modeText =>
      'Your node works right away for you and the people you invite.';

  @override
  String get modeOnlyMeText => 'Private. Free for you and accounts you invite.';

  @override
  String get modeParticipants => 'Participant network';

  @override
  String get modeParticipantsText =>
      'Share with other customers and earn credits. Coming later.';

  @override
  String get soon => 'Soon';

  @override
  String get continueLabel => 'Continue';

  @override
  String stepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get factUptime => 'Online for';

  @override
  String get limitsKeepOneHour => 'Keep at least one hour on.';

  @override
  String get accessInviteSent => 'Invitation sent';

  @override
  String get settingsNodeName => 'Node name';

  @override
  String get settingsOn => 'On';

  @override
  String get settingsOff => 'Off';

  @override
  String get signOutConfirm =>
      'Sign out of this phone? The node stops sharing.';

  @override
  String get settingsAllowed => 'Allowed';

  @override
  String get settingsRestricted => 'Restricted by battery saver. Tap to allow.';

  @override
  String get creditsTitle => 'Scraping credits';

  @override
  String get creditsPrivateNote =>
      'Private use earns no credits. With the participant network, traffic other customers send through this node will earn credits that pay part of your RunHarvester bill.';

  @override
  String get accessManage => 'Manage sharing on the website';

  @override
  String get accessManageHint =>
      'Invite people or remove access on runharvester.com.';

  @override
  String get menuVersion => 'Version';

  @override
  String get settingsAutostartMenu => 'Start after reboot';

  @override
  String get scheduleAllDay => 'All hours on means always.';
}
