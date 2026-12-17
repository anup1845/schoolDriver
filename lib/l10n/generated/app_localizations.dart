import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'School Driver'**
  String get appTitle;

  /// No description provided for @splashTagline.
  ///
  /// In en, this message translates to:
  /// **'Safe rides, every day'**
  String get splashTagline;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back, Driver'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your duties and start your trip.'**
  String get loginSubtitle;

  /// No description provided for @emailOrUsername.
  ///
  /// In en, this message translates to:
  /// **'Email or username'**
  String get emailOrUsername;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get fieldRequired;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @goodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get goodMorning;

  /// No description provided for @goodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get goodAfternoon;

  /// No description provided for @goodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get goodEvening;

  /// No description provided for @todaysDuties.
  ///
  /// In en, this message translates to:
  /// **'Today\'s duties'**
  String get todaysDuties;

  /// No description provided for @noSchedulesTitle.
  ///
  /// In en, this message translates to:
  /// **'No duties today'**
  String get noSchedulesTitle;

  /// No description provided for @noSchedulesMessage.
  ///
  /// In en, this message translates to:
  /// **'You have no schedules assigned for today. Pull down to refresh.'**
  String get noSchedulesMessage;

  /// No description provided for @studentsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No students} =1{1 student} other{{count} students}}'**
  String studentsCount(int count);

  /// No description provided for @pickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get pickup;

  /// No description provided for @drop.
  ///
  /// In en, this message translates to:
  /// **'Drop'**
  String get drop;

  /// No description provided for @pickupTrip.
  ///
  /// In en, this message translates to:
  /// **'Pickup trip'**
  String get pickupTrip;

  /// No description provided for @dropTrip.
  ///
  /// In en, this message translates to:
  /// **'Drop trip'**
  String get dropTrip;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get statusRunning;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// No description provided for @startTrip.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startTrip;

  /// No description provided for @continueTrip.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueTrip;

  /// No description provided for @tripInProgress.
  ///
  /// In en, this message translates to:
  /// **'Trip in progress'**
  String get tripInProgress;

  /// No description provided for @tripInProgressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap to return to your running trip'**
  String get tripInProgressSubtitle;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your network and try again.'**
  String get errorNetwork;

  /// No description provided for @errorServer.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on the server. Please try again.'**
  String get errorServer;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorUnknown;

  /// No description provided for @errorSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get errorSessionExpired;

  /// No description provided for @errorAccessDenied.
  ///
  /// In en, this message translates to:
  /// **'Access denied. Please sign in with a driver account.'**
  String get errorAccessDenied;

  /// No description provided for @startTripConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Start {type}?'**
  String startTripConfirmTitle(String type);

  /// No description provided for @startTripConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'The bus position will be shared live with the school until you end the trip.'**
  String get startTripConfirmMessage;

  /// No description provided for @permissionLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Location access needed'**
  String get permissionLocationTitle;

  /// No description provided for @permissionLocationMessage.
  ///
  /// In en, this message translates to:
  /// **'To share the bus position, allow location access \"All the time\". A trip cannot be tracked without it.'**
  String get permissionLocationMessage;

  /// No description provided for @permissionDeniedForever.
  ///
  /// In en, this message translates to:
  /// **'Location permission is blocked. Open settings and allow location \"All the time\".'**
  String get permissionDeniedForever;

  /// No description provided for @permissionWhileInUseOnly.
  ///
  /// In en, this message translates to:
  /// **'Location is allowed only while the app is open. Choose \"Allow all the time\" so tracking continues when the screen is off.'**
  String get permissionWhileInUseOnly;

  /// No description provided for @locationServiceDisabled.
  ///
  /// In en, this message translates to:
  /// **'Location services are turned off. Turn them on to track the trip.'**
  String get locationServiceDisabled;

  /// No description provided for @batteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep tracking reliable'**
  String get batteryTitle;

  /// No description provided for @batteryMessage.
  ///
  /// In en, this message translates to:
  /// **'Turn off battery optimisation for this app so GPS keeps working while the screen is off.'**
  String get batteryMessage;

  /// No description provided for @studentsMarked.
  ///
  /// In en, this message translates to:
  /// **'{marked} / {total} students marked'**
  String studentsMarked(int marked, int total);

  /// No description provided for @endTrip.
  ///
  /// In en, this message translates to:
  /// **'End trip'**
  String get endTrip;

  /// No description provided for @endTripConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'End this trip?'**
  String get endTripConfirmTitle;

  /// No description provided for @endTripConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'GPS sharing will stop for this trip.'**
  String get endTripConfirmMessage;

  /// No description provided for @endTripUnmarkedWarning.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 student is not marked yet.} other{{count} students are not marked yet.}}'**
  String endTripUnmarkedWarning(int count);

  /// No description provided for @absent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get absent;

  /// No description provided for @notRidingToday.
  ///
  /// In en, this message translates to:
  /// **'Not riding today'**
  String get notRidingToday;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @absentSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark {name} absent'**
  String absentSheetTitle(String name);

  /// No description provided for @absentNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Add a note (optional)'**
  String get absentNoteHint;

  /// No description provided for @absentReasonNotAtStop.
  ///
  /// In en, this message translates to:
  /// **'Not at the stop'**
  String get absentReasonNotAtStop;

  /// No description provided for @absentReasonGuardianInformed.
  ///
  /// In en, this message translates to:
  /// **'Guardian informed'**
  String get absentReasonGuardianInformed;

  /// No description provided for @absentReasonSick.
  ///
  /// In en, this message translates to:
  /// **'Sick'**
  String get absentReasonSick;

  /// No description provided for @markAbsent.
  ///
  /// In en, this message translates to:
  /// **'Mark absent'**
  String get markAbsent;

  /// No description provided for @searchStudents.
  ///
  /// In en, this message translates to:
  /// **'Search students'**
  String get searchStudents;

  /// No description provided for @noStudentsTitle.
  ///
  /// In en, this message translates to:
  /// **'No students on this trip'**
  String get noStudentsTitle;

  /// No description provided for @noSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No students match \"{query}\"'**
  String noSearchResults(String query);

  /// No description provided for @callGuardian.
  ///
  /// In en, this message translates to:
  /// **'Call guardian'**
  String get callGuardian;

  /// No description provided for @stopNumber.
  ///
  /// In en, this message translates to:
  /// **'Stop {number}'**
  String stopNumber(int number);

  /// No description provided for @rollNo.
  ///
  /// In en, this message translates to:
  /// **'Roll {roll}'**
  String rollNo(String roll);

  /// No description provided for @leftCount.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String leftCount(int count);

  /// No description provided for @gpsLive.
  ///
  /// In en, this message translates to:
  /// **'GPS live'**
  String get gpsLive;

  /// No description provided for @gpsStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting GPS…'**
  String get gpsStarting;

  /// No description provided for @gpsWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for GPS signal'**
  String get gpsWaiting;

  /// No description provided for @gpsOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline · {count} points saved'**
  String gpsOffline(int count);

  /// No description provided for @gpsPermissionMissing.
  ///
  /// In en, this message translates to:
  /// **'Location permission missing'**
  String get gpsPermissionMissing;

  /// No description provided for @gpsStopped.
  ///
  /// In en, this message translates to:
  /// **'GPS stopped'**
  String get gpsStopped;

  /// No description provided for @lastSync.
  ///
  /// In en, this message translates to:
  /// **'Synced {time}'**
  String lastSync(String time);

  /// No description provided for @tripStartedAt.
  ///
  /// In en, this message translates to:
  /// **'Started {time}'**
  String tripStartedAt(String time);

  /// No description provided for @centerOnBus.
  ///
  /// In en, this message translates to:
  /// **'Center on bus'**
  String get centerOnBus;

  /// No description provided for @showMap.
  ///
  /// In en, this message translates to:
  /// **'Show map'**
  String get showMap;

  /// No description provided for @hideMap.
  ///
  /// In en, this message translates to:
  /// **'Hide map'**
  String get hideMap;

  /// No description provided for @tripEndedTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip completed'**
  String get tripEndedTitle;

  /// No description provided for @tripEndedMessage.
  ///
  /// In en, this message translates to:
  /// **'Great job! GPS sharing has stopped.'**
  String get tripEndedMessage;

  /// No description provided for @unmarkedTitle.
  ///
  /// In en, this message translates to:
  /// **'Check the bus'**
  String get unmarkedTitle;

  /// No description provided for @unmarkedMessage.
  ///
  /// In en, this message translates to:
  /// **'These students were not marked. Please check the bus before leaving:'**
  String get unmarkedMessage;

  /// No description provided for @tripEndedByServer.
  ///
  /// In en, this message translates to:
  /// **'This trip is no longer running. GPS sharing has stopped.'**
  String get tripEndedByServer;

  /// No description provided for @sos.
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get sos;

  /// No description provided for @sosTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency SOS'**
  String get sosTitle;

  /// No description provided for @sosDescription.
  ///
  /// In en, this message translates to:
  /// **'School staff will be alerted immediately with your current location.'**
  String get sosDescription;

  /// No description provided for @sosMessageHint.
  ///
  /// In en, this message translates to:
  /// **'What happened? (optional)'**
  String get sosMessageHint;

  /// No description provided for @sosHoldToSend.
  ///
  /// In en, this message translates to:
  /// **'Hold for 2 seconds to send'**
  String get sosHoldToSend;

  /// No description provided for @sosSending.
  ///
  /// In en, this message translates to:
  /// **'Sending SOS…'**
  String get sosSending;

  /// No description provided for @sosSent.
  ///
  /// In en, this message translates to:
  /// **'SOS sent. School staff have been alerted.'**
  String get sosSent;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @permissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissions;

  /// No description provided for @locationAlways.
  ///
  /// In en, this message translates to:
  /// **'Location: all the time'**
  String get locationAlways;

  /// No description provided for @batteryOptimization.
  ///
  /// In en, this message translates to:
  /// **'Battery optimisation off'**
  String get batteryOptimization;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @granted.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get granted;

  /// No description provided for @notGranted.
  ///
  /// In en, this message translates to:
  /// **'Not allowed'**
  String get notGranted;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @logoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Log out of this device?'**
  String get logoutConfirm;

  /// No description provided for @logoutTripRunningWarning.
  ///
  /// In en, this message translates to:
  /// **'A trip is running. Logging out stops GPS sharing.'**
  String get logoutTripRunningWarning;

  /// No description provided for @routeMap.
  ///
  /// In en, this message translates to:
  /// **'Route map'**
  String get routeMap;

  /// No description provided for @roadRouteUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Road route unavailable, showing straight lines'**
  String get roadRouteUnavailable;

  /// No description provided for @fullScreenMap.
  ///
  /// In en, this message translates to:
  /// **'Full-screen map'**
  String get fullScreenMap;

  /// No description provided for @showWholeRoute.
  ///
  /// In en, this message translates to:
  /// **'Show whole route'**
  String get showWholeRoute;

  /// No description provided for @loginHeadline.
  ///
  /// In en, this message translates to:
  /// **'Ready for today\'s route?'**
  String get loginHeadline;

  /// No description provided for @connectionOk.
  ///
  /// In en, this message translates to:
  /// **'Server reachable'**
  String get connectionOk;

  /// No description provided for @connectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach this server'**
  String get connectionFailed;

  /// No description provided for @errorServerUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach {school}. Check your Wi-Fi or mobile data and try again.'**
  String errorServerUnreachable(String school);

  /// No description provided for @loginHelp.
  ///
  /// In en, this message translates to:
  /// **'Trouble signing in? Contact your school office.'**
  String get loginHelp;

  /// No description provided for @secureConnection.
  ///
  /// In en, this message translates to:
  /// **'Secure connection'**
  String get secureConnection;

  /// No description provided for @checkIn.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get checkIn;

  /// No description provided for @checkOut.
  ///
  /// In en, this message translates to:
  /// **'Check out'**
  String get checkOut;

  /// No description provided for @checkInAll.
  ///
  /// In en, this message translates to:
  /// **'Check in all ({count})'**
  String checkInAll(int count);

  /// No description provided for @checkOutAll.
  ///
  /// In en, this message translates to:
  /// **'Check out all ({count})'**
  String checkOutAll(int count);

  /// No description provided for @statusOnBus.
  ///
  /// In en, this message translates to:
  /// **'On the bus'**
  String get statusOnBus;

  /// No description provided for @statusAtSchool.
  ///
  /// In en, this message translates to:
  /// **'Reached school'**
  String get statusAtSchool;

  /// No description provided for @statusDroppedOff.
  ///
  /// In en, this message translates to:
  /// **'Dropped off'**
  String get statusDroppedOff;

  /// No description provided for @checkedInAt.
  ///
  /// In en, this message translates to:
  /// **'In {time}'**
  String checkedInAt(String time);

  /// No description provided for @checkedOutAt.
  ///
  /// In en, this message translates to:
  /// **'Out {time}'**
  String checkedOutAt(String time);

  /// No description provided for @onBusCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nobody on the bus} =1{1 on the bus} other{{count} on the bus}}'**
  String onBusCount(int count);

  /// No description provided for @atSchool.
  ///
  /// In en, this message translates to:
  /// **'At school'**
  String get atSchool;

  /// No description provided for @schoolPickupMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 student is still on the bus.} other{{count} students are still on the bus.}}'**
  String schoolPickupMessage(int count);

  /// No description provided for @schoolDropMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 student to check in before leaving.} other{{count} students to check in before leaving.}}'**
  String schoolDropMessage(int count);

  /// No description provided for @checkOutAllConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Check out 1 student?} other{Check out {count} students?}}'**
  String checkOutAllConfirmTitle(int count);

  /// No description provided for @checkOutAllConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Guardians will be told their child reached school safely. Do this only at school.'**
  String get checkOutAllConfirmMessage;

  /// No description provided for @checkInAllConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Check in 1 student?} other{Check in {count} students?}}'**
  String checkInAllConfirmTitle(int count);

  /// No description provided for @checkInAllConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Guardians will be told their child is on the bus.'**
  String get checkInAllConfirmMessage;

  /// No description provided for @endRunningTripFirst.
  ///
  /// In en, this message translates to:
  /// **'End the running trip first'**
  String get endRunningTripFirst;

  /// No description provided for @backgroundLimitedTitle.
  ///
  /// In en, this message translates to:
  /// **'Tracking may stop if the phone closes the app'**
  String get backgroundLimitedTitle;

  /// No description provided for @backgroundLimitedMessage.
  ///
  /// In en, this message translates to:
  /// **'Allow location \"All the time\" and turn off battery optimisation, so tracking comes back on its own after a restart.'**
  String get backgroundLimitedMessage;

  /// No description provided for @backgroundLimitedFix.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get backgroundLimitedFix;

  /// No description provided for @clockWrongTitle.
  ///
  /// In en, this message translates to:
  /// **'Phone time is wrong'**
  String get clockWrongTitle;

  /// No description provided for @clockWrongMessage.
  ///
  /// In en, this message translates to:
  /// **'Turn on automatic date & time, otherwise guardians will not see the bus move.'**
  String get clockWrongMessage;

  /// No description provided for @endTripDropOnBusWarning.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 student is still on the bus.} other{{count} students are still on the bus.}}'**
  String endTripDropOnBusWarning(int count);

  /// No description provided for @heroNextTrip.
  ///
  /// In en, this message translates to:
  /// **'Next trip'**
  String get heroNextTrip;

  /// No description provided for @heroInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get heroInProgress;

  /// No description provided for @heroAllDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'All done for today'**
  String get heroAllDoneTitle;

  /// No description provided for @heroAllDoneMessage.
  ///
  /// In en, this message translates to:
  /// **'Every trip is completed. Thank you, drive safe!'**
  String get heroAllDoneMessage;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tripsDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} trips done'**
  String tripsDone(int done, int total);

  /// No description provided for @startPickup.
  ///
  /// In en, this message translates to:
  /// **'Start pickup'**
  String get startPickup;

  /// No description provided for @startDrop.
  ///
  /// In en, this message translates to:
  /// **'Start drop'**
  String get startDrop;

  /// No description provided for @continueTripLong.
  ///
  /// In en, this message translates to:
  /// **'Continue trip'**
  String get continueTripLong;

  /// No description provided for @stopsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 stop} other{{count} stops}}'**
  String stopsCount(int count);

  /// No description provided for @startsAt.
  ///
  /// In en, this message translates to:
  /// **'Starts {time}'**
  String startsAt(String time);

  /// No description provided for @openSettingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Profile and settings'**
  String get openSettingsTooltip;

  /// No description provided for @elapsed.
  ///
  /// In en, this message translates to:
  /// **'Elapsed'**
  String get elapsed;

  /// No description provided for @marked.
  ///
  /// In en, this message translates to:
  /// **'Marked'**
  String get marked;

  /// No description provided for @onBus.
  ///
  /// In en, this message translates to:
  /// **'On bus'**
  String get onBus;

  /// No description provided for @studentsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{All students marked} =1{1 student left} other{{count} students left}}'**
  String studentsLeft(int count);

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @switchToDark.
  ///
  /// In en, this message translates to:
  /// **'Switch to dark mode'**
  String get switchToDark;

  /// No description provided for @switchToLight.
  ///
  /// In en, this message translates to:
  /// **'Switch to light mode'**
  String get switchToLight;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get filterWaiting;

  /// No description provided for @filterDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get filterDone;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingTitle1.
  ///
  /// In en, this message translates to:
  /// **'Every route.\nRight on time.'**
  String get onboardingTitle1;

  /// No description provided for @onboardingBody1.
  ///
  /// In en, this message translates to:
  /// **'Your duties for the day are ready the moment you sign in.'**
  String get onboardingBody1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In en, this message translates to:
  /// **'Live tracking,\nbuilt in.'**
  String get onboardingTitle2;

  /// No description provided for @onboardingBody2.
  ///
  /// In en, this message translates to:
  /// **'The school sees the bus move in real time, even when the signal drops.'**
  String get onboardingBody2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In en, this message translates to:
  /// **'Every student,\naccounted for.'**
  String get onboardingTitle3;

  /// No description provided for @onboardingBody3.
  ///
  /// In en, this message translates to:
  /// **'Check students in and out at each stop with a single tap.'**
  String get onboardingBody3;

  /// No description provided for @onboardingStep.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboardingStep(int current, int total);

  /// No description provided for @onboardingChipOnTheWay.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get onboardingChipOnTheWay;

  /// No description provided for @onboardingChipArrived.
  ///
  /// In en, this message translates to:
  /// **'Arrived on time'**
  String get onboardingChipArrived;

  /// No description provided for @onboardingLive.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get onboardingLive;

  /// No description provided for @onboardingNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Bus arriving soon'**
  String get onboardingNoticeTitle;

  /// No description provided for @onboardingOnBoard.
  ///
  /// In en, this message translates to:
  /// **'on board'**
  String get onboardingOnBoard;

  /// No description provided for @onboardingEtaMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 min away} other{{minutes} min away}}'**
  String onboardingEtaMinutes(int minutes);

  /// No description provided for @onboardingArrivedTitle.
  ///
  /// In en, this message translates to:
  /// **'Arrived at school'**
  String get onboardingArrivedTitle;

  /// No description provided for @onboardingArrivedBody.
  ///
  /// In en, this message translates to:
  /// **'Right on time'**
  String get onboardingArrivedBody;

  /// No description provided for @signingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get signingIn;

  /// No description provided for @splashStepSession.
  ///
  /// In en, this message translates to:
  /// **'Checking your sign-in…'**
  String get splashStepSession;

  /// No description provided for @splashStepTrips.
  ///
  /// In en, this message translates to:
  /// **'Loading today\'s trips…'**
  String get splashStepTrips;

  /// No description provided for @splashStepReady.
  ///
  /// In en, this message translates to:
  /// **'All set'**
  String get splashStepReady;

  /// No description provided for @splashProgress.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get splashProgress;

  /// No description provided for @todayStatTrips.
  ///
  /// In en, this message translates to:
  /// **'Trips done'**
  String get todayStatTrips;

  /// No description provided for @todayStatStudents.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get todayStatStudents;

  /// No description provided for @todayStatDuties.
  ///
  /// In en, this message translates to:
  /// **'Duties'**
  String get todayStatDuties;

  /// No description provided for @todayBadgeUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get todayBadgeUpcoming;

  /// No description provided for @studentsSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get studentsSheetTitle;

  /// No description provided for @mapUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No map for this route'**
  String get mapUnavailable;

  /// No description provided for @showStudentList.
  ///
  /// In en, this message translates to:
  /// **'Show student list'**
  String get showStudentList;

  /// No description provided for @hideStudentList.
  ///
  /// In en, this message translates to:
  /// **'Hide student list'**
  String get hideStudentList;

  /// No description provided for @settingsDriverRole.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get settingsDriverRole;

  /// No description provided for @permissionAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get permissionAllow;

  /// No description provided for @permissionsSummary.
  ///
  /// In en, this message translates to:
  /// **'{granted} of {total} allowed'**
  String permissionsSummary(int granted, int total);

  /// No description provided for @permissionsAllSet.
  ///
  /// In en, this message translates to:
  /// **'Everything is set for live tracking'**
  String get permissionsAllSet;

  /// No description provided for @permissionsNeedAttention.
  ///
  /// In en, this message translates to:
  /// **'Allow these so GPS keeps sharing'**
  String get permissionsNeedAttention;

  /// No description provided for @logoutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {name}'**
  String logoutSubtitle(String name);

  /// No description provided for @chooseCountry.
  ///
  /// In en, this message translates to:
  /// **'Choose your country'**
  String get chooseCountry;

  /// No description provided for @chooseCity.
  ///
  /// In en, this message translates to:
  /// **'Choose your city'**
  String get chooseCity;

  /// No description provided for @chooseSchool.
  ///
  /// In en, this message translates to:
  /// **'Choose your school'**
  String get chooseSchool;

  /// No description provided for @chooseSchoolIntro.
  ///
  /// In en, this message translates to:
  /// **'Find your school to sign in.'**
  String get chooseSchoolIntro;

  /// No description provided for @changeSchool.
  ///
  /// In en, this message translates to:
  /// **'Change school'**
  String get changeSchool;

  /// No description provided for @noCountries.
  ///
  /// In en, this message translates to:
  /// **'No countries available yet'**
  String get noCountries;

  /// No description provided for @noCities.
  ///
  /// In en, this message translates to:
  /// **'No cities in this country yet'**
  String get noCities;

  /// No description provided for @noSchools.
  ///
  /// In en, this message translates to:
  /// **'No schools in this city yet'**
  String get noSchools;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches found'**
  String get noMatches;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String stepOf(int step, int total);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
