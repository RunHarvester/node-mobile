import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppStrings
/// returned by `AppStrings.of(context)`.
///
/// Applications need to include `AppStrings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppStrings.localizationsDelegates,
///   supportedLocales: AppStrings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppStrings.supportedLocales
/// property.
abstract class AppStrings {
  AppStrings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppStrings of(BuildContext context) {
    return Localizations.of<AppStrings>(context, AppStrings)!;
  }

  static const LocalizationsDelegate<AppStrings> delegate =
      _AppStringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'RunHarvester Node'**
  String get appName;

  /// No description provided for @stateSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get stateSignedOut;

  /// No description provided for @reasonSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use this phone as your own proxy.'**
  String get reasonSignedOut;

  /// No description provided for @stateOff.
  ///
  /// In en, this message translates to:
  /// **'Not sharing'**
  String get stateOff;

  /// No description provided for @reasonOff.
  ///
  /// In en, this message translates to:
  /// **'Nothing goes through this phone.'**
  String get reasonOff;

  /// No description provided for @stateConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get stateConnecting;

  /// No description provided for @reasonConnecting.
  ///
  /// In en, this message translates to:
  /// **'Opening a secure tunnel to RunHarvester.'**
  String get reasonConnecting;

  /// No description provided for @stateOnline.
  ///
  /// In en, this message translates to:
  /// **'Sharing'**
  String get stateOnline;

  /// No description provided for @reasonOnlinePrivate.
  ///
  /// In en, this message translates to:
  /// **'Your RunHarvester jobs reach websites through this phone.'**
  String get reasonOnlinePrivate;

  /// No description provided for @statePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get statePaused;

  /// No description provided for @reasonPausedBattery.
  ///
  /// In en, this message translates to:
  /// **'Not charging. Resumes when plugged in.'**
  String get reasonPausedBattery;

  /// No description provided for @reasonPausedMetered.
  ///
  /// In en, this message translates to:
  /// **'Mobile data in use. Resumes on Wi-Fi.'**
  String get reasonPausedMetered;

  /// No description provided for @reasonPausedSchedule.
  ///
  /// In en, this message translates to:
  /// **'Outside your schedule. Resumes when the next window starts.'**
  String get reasonPausedSchedule;

  /// No description provided for @reasonPausedDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'Daily data cap reached. Resumes at midnight.'**
  String get reasonPausedDailyLimit;

  /// No description provided for @reasonPausedMonthlyLimit.
  ///
  /// In en, this message translates to:
  /// **'Monthly data volume reached. Resumes next month.'**
  String get reasonPausedMonthlyLimit;

  /// No description provided for @stateUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Can’t reach RunHarvester'**
  String get stateUnreachable;

  /// No description provided for @stateRevoked.
  ///
  /// In en, this message translates to:
  /// **'Access revoked'**
  String get stateRevoked;

  /// No description provided for @reasonRevoked.
  ///
  /// In en, this message translates to:
  /// **'This node was disconnected from your account on runharvester.com.'**
  String get reasonRevoked;

  /// No description provided for @stateUpdateRequired.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get stateUpdateRequired;

  /// No description provided for @reasonUpdateRequired.
  ///
  /// In en, this message translates to:
  /// **'This version can no longer connect. Update the app to keep sharing.'**
  String get reasonUpdateRequired;

  /// No description provided for @stateReplaced.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get stateReplaced;

  /// No description provided for @reasonReplaced.
  ///
  /// In en, this message translates to:
  /// **'This node connected from another place. Turn it on to take it back.'**
  String get reasonReplaced;

  /// No description provided for @reasonPausedManual.
  ///
  /// In en, this message translates to:
  /// **'You paused the node. It resumes at {resumeAt}.'**
  String reasonPausedManual(String resumeAt);

  /// No description provided for @reasonUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Check your internet connection. Retrying in {seconds} s (attempt {attempt}).'**
  String reasonUnreachable(int seconds, int attempt);

  /// No description provided for @actionResumeNow.
  ///
  /// In en, this message translates to:
  /// **'Resume now'**
  String get actionResumeNow;

  /// No description provided for @actionRetryNow.
  ///
  /// In en, this message translates to:
  /// **'Retry now'**
  String get actionRetryNow;

  /// No description provided for @actionSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get actionSignInAgain;

  /// No description provided for @actionTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Start sharing'**
  String get actionTurnOn;

  /// No description provided for @actionTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get actionTurnOff;

  /// No description provided for @accountUnknown.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get accountUnknown;

  /// No description provided for @modeOnlyMe.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get modeOnlyMe;

  /// No description provided for @factExit.
  ///
  /// In en, this message translates to:
  /// **'Websites see'**
  String get factExit;

  /// No description provided for @factExitHint.
  ///
  /// In en, this message translates to:
  /// **'The address and country websites see when traffic leaves through this phone.'**
  String get factExitHint;

  /// No description provided for @factChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get factChecking;

  /// No description provided for @factAccess.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get factAccess;

  /// No description provided for @factSharingFor.
  ///
  /// In en, this message translates to:
  /// **'Sharing for'**
  String get factSharingFor;

  /// No description provided for @factLastConnection.
  ///
  /// In en, this message translates to:
  /// **'Last connection'**
  String get factLastConnection;

  /// No description provided for @factLimits.
  ///
  /// In en, this message translates to:
  /// **'Limits'**
  String get factLimits;

  /// No description provided for @factNoneToday.
  ///
  /// In en, this message translates to:
  /// **'None today'**
  String get factNoneToday;

  /// No description provided for @factNotSharing.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get factNotSharing;

  /// No description provided for @limitsNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get limitsNone;

  /// No description provided for @limitsNotSet.
  ///
  /// In en, this message translates to:
  /// **'No limit set'**
  String get limitsNotSet;

  /// No description provided for @limitsOnSchedule.
  ///
  /// In en, this message translates to:
  /// **'on a schedule'**
  String get limitsOnSchedule;

  /// No description provided for @trafficTitle.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get trafficTitle;

  /// No description provided for @trafficSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed now'**
  String get trafficSpeed;

  /// No description provided for @trafficToday.
  ///
  /// In en, this message translates to:
  /// **'Traffic today'**
  String get trafficToday;

  /// No description provided for @trafficThisHour.
  ///
  /// In en, this message translates to:
  /// **'This hour'**
  String get trafficThisHour;

  /// No description provided for @trafficConnections.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get trafficConnections;

  /// No description provided for @atClock.
  ///
  /// In en, this message translates to:
  /// **'at {time}'**
  String atClock(String time);

  /// No description provided for @speedPair.
  ///
  /// In en, this message translates to:
  /// **'↓ {down}  ↑ {up} Mbit/s'**
  String speedPair(String down, String up);

  /// No description provided for @connections.
  ///
  /// In en, this message translates to:
  /// **'{now} now · {today} today'**
  String connections(int now, int today);

  /// No description provided for @perDay.
  ///
  /// In en, this message translates to:
  /// **'{volume} a day'**
  String perDay(String volume);

  /// No description provided for @nodeNamePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Node name'**
  String get nodeNamePlaceholder;

  /// No description provided for @routeThisPhone.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get routeThisPhone;

  /// No description provided for @routeRunHarvester.
  ///
  /// In en, this message translates to:
  /// **'RunHarvester'**
  String get routeRunHarvester;

  /// No description provided for @routeWebsites.
  ///
  /// In en, this message translates to:
  /// **'Websites'**
  String get routeWebsites;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get tabActivity;

  /// No description provided for @tabAccess.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get tabAccess;

  /// No description provided for @tabLimits.
  ///
  /// In en, this message translates to:
  /// **'Limits'**
  String get tabLimits;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @upload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get upload;

  /// No description provided for @rateUnit.
  ///
  /// In en, this message translates to:
  /// **'Mbit/s'**
  String get rateUnit;

  /// No description provided for @noTraffic.
  ///
  /// In en, this message translates to:
  /// **'No traffic right now'**
  String get noTraffic;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Traffic today'**
  String get today;

  /// No description provided for @openSessions.
  ///
  /// In en, this message translates to:
  /// **'Connections now'**
  String get openSessions;

  /// No description provided for @sessionsToday.
  ///
  /// In en, this message translates to:
  /// **'Connections today'**
  String get sessionsToday;

  /// No description provided for @sessionsTodayCount.
  ///
  /// In en, this message translates to:
  /// **'{count} today'**
  String sessionsTodayCount(int count);

  /// No description provided for @hourlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Traffic today by hour'**
  String get hourlyTitle;

  /// No description provided for @hourlyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No traffic yet today'**
  String get hourlyEmpty;

  /// No description provided for @hourlyEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add this node to a proxy profile on runharvester.com and send a job through it.'**
  String get hourlyEmptyHint;

  /// No description provided for @openProxyProfiles.
  ///
  /// In en, this message translates to:
  /// **'Open proxy profiles'**
  String get openProxyProfiles;

  /// No description provided for @chartStart.
  ///
  /// In en, this message translates to:
  /// **'30 s ago'**
  String get chartStart;

  /// No description provided for @chartEnd.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get chartEnd;

  /// No description provided for @chartScale.
  ///
  /// In en, this message translates to:
  /// **'{topMegabits} Mbit/s'**
  String chartScale(String topMegabits);

  /// No description provided for @hourlyMax.
  ///
  /// In en, this message translates to:
  /// **'Busiest hour: {volume}'**
  String hourlyMax(String volume);

  /// No description provided for @ofCapToday.
  ///
  /// In en, this message translates to:
  /// **'Traffic today, of {cap}'**
  String ofCapToday(String cap);

  /// No description provided for @accessTitle.
  ///
  /// In en, this message translates to:
  /// **'People with access'**
  String get accessTitle;

  /// No description provided for @accessNote.
  ///
  /// In en, this message translates to:
  /// **'Private use is free for everyone listed'**
  String get accessNote;

  /// No description provided for @accessYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get accessYou;

  /// No description provided for @accessOwner.
  ///
  /// In en, this message translates to:
  /// **'owner'**
  String get accessOwner;

  /// No description provided for @accessActive.
  ///
  /// In en, this message translates to:
  /// **'accepted'**
  String get accessActive;

  /// No description provided for @accessPending.
  ///
  /// In en, this message translates to:
  /// **'waiting'**
  String get accessPending;

  /// No description provided for @accessPendingInvitation.
  ///
  /// In en, this message translates to:
  /// **'Pending invitation'**
  String get accessPendingInvitation;

  /// No description provided for @accessLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load who has access'**
  String get accessLoadFailed;

  /// No description provided for @accessEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nobody else can use this node yet.'**
  String get accessEmpty;

  /// No description provided for @accessLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get accessLoading;

  /// No description provided for @accessOffline.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see who can use this node.'**
  String get accessOffline;

  /// No description provided for @accessInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get accessInvite;

  /// No description provided for @accessInviteHint.
  ///
  /// In en, this message translates to:
  /// **'E-mail or account ID'**
  String get accessInviteHint;

  /// No description provided for @accessRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove access'**
  String get accessRemove;

  /// No description provided for @accessAccount.
  ///
  /// In en, this message translates to:
  /// **'Account {userId}'**
  String accessAccount(int userId);

  /// No description provided for @accessId.
  ///
  /// In en, this message translates to:
  /// **'ID {userId}'**
  String accessId(int userId);

  /// No description provided for @limitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your limits'**
  String get limitsTitle;

  /// No description provided for @limitsNote.
  ///
  /// In en, this message translates to:
  /// **'Apply to all traffic through this node'**
  String get limitsNote;

  /// No description provided for @limitSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed limit'**
  String get limitSpeed;

  /// No description provided for @limitDailyCap.
  ///
  /// In en, this message translates to:
  /// **'Daily data cap'**
  String get limitDailyCap;

  /// No description provided for @limitNone.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get limitNone;

  /// No description provided for @limitSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get limitSchedule;

  /// No description provided for @limitScheduleHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the hours when this node may carry traffic. All hours on means always.'**
  String get limitScheduleHint;

  /// No description provided for @limitBattery.
  ///
  /// In en, this message translates to:
  /// **'Only while charging'**
  String get limitBattery;

  /// No description provided for @limitBatteryHint.
  ///
  /// In en, this message translates to:
  /// **'No traffic on battery power, so it doesn’t drain.'**
  String get limitBatteryHint;

  /// No description provided for @limitMetered.
  ///
  /// In en, this message translates to:
  /// **'Only on Wi-Fi'**
  String get limitMetered;

  /// No description provided for @limitMeteredHint.
  ///
  /// In en, this message translates to:
  /// **'No traffic on mobile data or any connection Android marks as metered.'**
  String get limitMeteredHint;

  /// No description provided for @limitUdp.
  ///
  /// In en, this message translates to:
  /// **'Allow UDP'**
  String get limitUdp;

  /// No description provided for @limitUdpHint.
  ///
  /// In en, this message translates to:
  /// **'Lets browsers use QUIC (HTTP/3) through this phone. Off, they fall back to TCP.'**
  String get limitUdpHint;

  /// No description provided for @limitsFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save limits: {error}'**
  String limitsFailed(String error);

  /// No description provided for @weekdayMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get weekdaySat;

  /// No description provided for @weekdaySun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get weekdaySun;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsAutostart.
  ///
  /// In en, this message translates to:
  /// **'Start after reboot'**
  String get settingsAutostart;

  /// No description provided for @settingsAutostartHint.
  ///
  /// In en, this message translates to:
  /// **'Starts sharing when the phone boots'**
  String get settingsAutostartHint;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsBattery.
  ///
  /// In en, this message translates to:
  /// **'Background activity'**
  String get settingsBattery;

  /// No description provided for @menuOpenSite.
  ///
  /// In en, this message translates to:
  /// **'Open runharvester.com'**
  String get menuOpenSite;

  /// No description provided for @menuSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get menuSignOut;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutText.
  ///
  /// In en, this message translates to:
  /// **'Uses this phone as your own exit for RunHarvester jobs. It opens no inbound port and never records which sites were visited.'**
  String get aboutText;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get aboutVersion;

  /// No description provided for @aboutPlatform.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get aboutPlatform;

  /// No description provided for @aboutDeveloper.
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get aboutDeveloper;

  /// No description provided for @aboutDeveloperName.
  ///
  /// In en, this message translates to:
  /// **'RunHarvester'**
  String get aboutDeveloperName;

  /// No description provided for @aboutWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get aboutWebsite;

  /// No description provided for @aboutSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get aboutSupport;

  /// No description provided for @aboutLicense.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get aboutLicense;

  /// No description provided for @aboutLicenseName.
  ///
  /// In en, this message translates to:
  /// **'GPL-3.0-or-later'**
  String get aboutLicenseName;

  /// No description provided for @aboutClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get aboutClose;

  /// No description provided for @aboutCopyright.
  ///
  /// In en, this message translates to:
  /// **'© 2026 Isentró Kft.'**
  String get aboutCopyright;

  /// No description provided for @hintNotificationsOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off. The node keeps running, but you won’t see its status in the shade.'**
  String get hintNotificationsOff;

  /// No description provided for @hintBatteryOptimization.
  ///
  /// In en, this message translates to:
  /// **'Android may stop the node to save battery. Allow it to run in the background.'**
  String get hintBatteryOptimization;

  /// No description provided for @hintOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get hintOpenSettings;

  /// No description provided for @hintDismiss.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get hintDismiss;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailable;

  /// No description provided for @updateInstall.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateInstall;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading the update…'**
  String get updateDownloading;

  /// No description provided for @updateReady.
  ///
  /// In en, this message translates to:
  /// **'The update is ready.'**
  String get updateReady;

  /// No description provided for @updateRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart to update'**
  String get updateRestart;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Use this phone as your own proxy'**
  String get signInTitle;

  /// No description provided for @signInText.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your RunHarvester account. Your browser opens a page that shows exactly what this app is allowed to do.'**
  String get signInText;

  /// No description provided for @signInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in with browser'**
  String get signInButton;

  /// No description provided for @signInWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the browser…'**
  String get signInWaiting;

  /// No description provided for @signInWaitingText.
  ///
  /// In en, this message translates to:
  /// **'Approve the sign-in in your browser, then come back here.'**
  String get signInWaitingText;

  /// No description provided for @signInCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get signInCancel;

  /// No description provided for @signInCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get signInCopyLink;

  /// No description provided for @signInLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get signInLinkCopied;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed: {error}'**
  String signInFailed(String error);

  /// No description provided for @modeTitle.
  ///
  /// In en, this message translates to:
  /// **'Who can use this node?'**
  String get modeTitle;

  /// No description provided for @modeText.
  ///
  /// In en, this message translates to:
  /// **'Your node works right away for you and the people you invite.'**
  String get modeText;

  /// No description provided for @modeOnlyMeText.
  ///
  /// In en, this message translates to:
  /// **'Private. Free for you and accounts you invite.'**
  String get modeOnlyMeText;

  /// No description provided for @modeParticipants.
  ///
  /// In en, this message translates to:
  /// **'Participant network'**
  String get modeParticipants;

  /// No description provided for @modeParticipantsText.
  ///
  /// In en, this message translates to:
  /// **'Share with other customers and earn credits. Coming later.'**
  String get modeParticipantsText;

  /// No description provided for @soon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get soon;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String stepOf(int step, int total);

  /// No description provided for @factUptime.
  ///
  /// In en, this message translates to:
  /// **'Online for'**
  String get factUptime;

  /// No description provided for @limitsKeepOneHour.
  ///
  /// In en, this message translates to:
  /// **'Keep at least one hour on.'**
  String get limitsKeepOneHour;

  /// No description provided for @accessInviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent'**
  String get accessInviteSent;

  /// No description provided for @settingsNodeName.
  ///
  /// In en, this message translates to:
  /// **'Node name'**
  String get settingsNodeName;

  /// No description provided for @settingsOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingsOn;

  /// No description provided for @settingsOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsOff;

  /// No description provided for @signOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign out of this phone? The node stops sharing.'**
  String get signOutConfirm;

  /// No description provided for @settingsAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get settingsAllowed;

  /// No description provided for @settingsRestricted.
  ///
  /// In en, this message translates to:
  /// **'Restricted by battery saver. Tap to allow.'**
  String get settingsRestricted;

  /// No description provided for @creditsTitle.
  ///
  /// In en, this message translates to:
  /// **'Scraping credits'**
  String get creditsTitle;

  /// No description provided for @creditsPrivateNote.
  ///
  /// In en, this message translates to:
  /// **'Private use earns no credits. With the participant network, traffic other customers send through this node will earn credits that pay part of your RunHarvester bill.'**
  String get creditsPrivateNote;

  /// No description provided for @accessManage.
  ///
  /// In en, this message translates to:
  /// **'Manage sharing on the website'**
  String get accessManage;

  /// No description provided for @accessManageHint.
  ///
  /// In en, this message translates to:
  /// **'Invite people or remove access on runharvester.com.'**
  String get accessManageHint;

  /// No description provided for @menuVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get menuVersion;

  /// No description provided for @settingsAutostartMenu.
  ///
  /// In en, this message translates to:
  /// **'Start after reboot'**
  String get settingsAutostartMenu;

  /// No description provided for @scheduleAllDay.
  ///
  /// In en, this message translates to:
  /// **'All hours on means always.'**
  String get scheduleAllDay;
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  Future<AppStrings> load(Locale locale) {
    return SynchronousFuture<AppStrings>(lookupAppStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppStringsDelegate old) => false;
}

AppStrings lookupAppStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppStringsEn();
  }

  throw FlutterError(
    'AppStrings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
