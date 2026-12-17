// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'School Driver';

  @override
  String get splashTagline => 'Safe rides, every day';

  @override
  String get loginTitle => 'Welcome back, Driver';

  @override
  String get loginSubtitle => 'Sign in to see your duties and start your trip.';

  @override
  String get emailOrUsername => 'Email or username';

  @override
  String get password => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String get fieldRequired => 'This field is required';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get goodMorning => 'Good morning';

  @override
  String get goodAfternoon => 'Good afternoon';

  @override
  String get goodEvening => 'Good evening';

  @override
  String get todaysDuties => 'Today\'s duties';

  @override
  String get noSchedulesTitle => 'No duties today';

  @override
  String get noSchedulesMessage =>
      'You have no schedules assigned for today. Pull down to refresh.';

  @override
  String studentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count students',
      one: '1 student',
      zero: 'No students',
    );
    return '$_temp0';
  }

  @override
  String get pickup => 'Pickup';

  @override
  String get drop => 'Drop';

  @override
  String get pickupTrip => 'Pickup trip';

  @override
  String get dropTrip => 'Drop trip';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusRunning => 'Running';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get startTrip => 'Start';

  @override
  String get continueTrip => 'Continue';

  @override
  String get tripInProgress => 'Trip in progress';

  @override
  String get tripInProgressSubtitle => 'Tap to return to your running trip';

  @override
  String get open => 'Open';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get start => 'Start';

  @override
  String get done => 'Done';

  @override
  String get allow => 'Allow';

  @override
  String get notNow => 'Not now';

  @override
  String get openSettings => 'Open settings';

  @override
  String get errorNetwork =>
      'No internet connection. Check your network and try again.';

  @override
  String get errorServer =>
      'Something went wrong on the server. Please try again.';

  @override
  String get errorUnknown => 'Something went wrong. Please try again.';

  @override
  String get errorSessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get errorAccessDenied =>
      'Access denied. Please sign in with a driver account.';

  @override
  String startTripConfirmTitle(String type) {
    return 'Start $type?';
  }

  @override
  String get startTripConfirmMessage =>
      'The bus position will be shared live with the school until you end the trip.';

  @override
  String get permissionLocationTitle => 'Location access needed';

  @override
  String get permissionLocationMessage =>
      'To share the bus position, allow location access \"All the time\". A trip cannot be tracked without it.';

  @override
  String get permissionDeniedForever =>
      'Location permission is blocked. Open settings and allow location \"All the time\".';

  @override
  String get permissionWhileInUseOnly =>
      'Location is allowed only while the app is open. Choose \"Allow all the time\" so tracking continues when the screen is off.';

  @override
  String get locationServiceDisabled =>
      'Location services are turned off. Turn them on to track the trip.';

  @override
  String get batteryTitle => 'Keep tracking reliable';

  @override
  String get batteryMessage =>
      'Turn off battery optimisation for this app so GPS keeps working while the screen is off.';

  @override
  String studentsMarked(int marked, int total) {
    return '$marked / $total students marked';
  }

  @override
  String get endTrip => 'End trip';

  @override
  String get endTripConfirmTitle => 'End this trip?';

  @override
  String get endTripConfirmMessage => 'GPS sharing will stop for this trip.';

  @override
  String endTripUnmarkedWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count students are not marked yet.',
      one: '1 student is not marked yet.',
    );
    return '$_temp0';
  }

  @override
  String get absent => 'Absent';

  @override
  String get notRidingToday => 'Not riding today';

  @override
  String get change => 'Change';

  @override
  String absentSheetTitle(String name) {
    return 'Mark $name absent';
  }

  @override
  String get absentNoteHint => 'Add a note (optional)';

  @override
  String get absentReasonNotAtStop => 'Not at the stop';

  @override
  String get absentReasonGuardianInformed => 'Guardian informed';

  @override
  String get absentReasonSick => 'Sick';

  @override
  String get markAbsent => 'Mark absent';

  @override
  String get searchStudents => 'Search students';

  @override
  String get noStudentsTitle => 'No students on this trip';

  @override
  String noSearchResults(String query) {
    return 'No students match \"$query\"';
  }

  @override
  String get callGuardian => 'Call guardian';

  @override
  String stopNumber(int number) {
    return 'Stop $number';
  }

  @override
  String rollNo(String roll) {
    return 'Roll $roll';
  }

  @override
  String leftCount(int count) {
    return '$count left';
  }

  @override
  String get gpsLive => 'GPS live';

  @override
  String get gpsStarting => 'Starting GPS…';

  @override
  String get gpsWaiting => 'Waiting for GPS signal';

  @override
  String gpsOffline(int count) {
    return 'Offline · $count points saved';
  }

  @override
  String get gpsPermissionMissing => 'Location permission missing';

  @override
  String get gpsStopped => 'GPS stopped';

  @override
  String lastSync(String time) {
    return 'Synced $time';
  }

  @override
  String tripStartedAt(String time) {
    return 'Started $time';
  }

  @override
  String get centerOnBus => 'Center on bus';

  @override
  String get showMap => 'Show map';

  @override
  String get hideMap => 'Hide map';

  @override
  String get tripEndedTitle => 'Trip completed';

  @override
  String get tripEndedMessage => 'Great job! GPS sharing has stopped.';

  @override
  String get unmarkedTitle => 'Check the bus';

  @override
  String get unmarkedMessage =>
      'These students were not marked. Please check the bus before leaving:';

  @override
  String get tripEndedByServer =>
      'This trip is no longer running. GPS sharing has stopped.';

  @override
  String get sos => 'SOS';

  @override
  String get sosTitle => 'Emergency SOS';

  @override
  String get sosDescription =>
      'School staff will be alerted immediately with your current location.';

  @override
  String get sosMessageHint => 'What happened? (optional)';

  @override
  String get sosHoldToSend => 'Hold for 2 seconds to send';

  @override
  String get sosSending => 'Sending SOS…';

  @override
  String get sosSent => 'SOS sent. School staff have been alerted.';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get arabic => 'العربية';

  @override
  String get permissions => 'Permissions';

  @override
  String get locationAlways => 'Location: all the time';

  @override
  String get batteryOptimization => 'Battery optimisation off';

  @override
  String get notifications => 'Notifications';

  @override
  String get granted => 'Allowed';

  @override
  String get notGranted => 'Not allowed';

  @override
  String get logout => 'Log out';

  @override
  String get logoutConfirm => 'Log out of this device?';

  @override
  String get logoutTripRunningWarning =>
      'A trip is running. Logging out stops GPS sharing.';

  @override
  String get routeMap => 'Route map';

  @override
  String get roadRouteUnavailable =>
      'Road route unavailable, showing straight lines';

  @override
  String get fullScreenMap => 'Full-screen map';

  @override
  String get showWholeRoute => 'Show whole route';

  @override
  String get loginHeadline => 'Ready for today\'s route?';

  @override
  String get connectionOk => 'Server reachable';

  @override
  String get connectionFailed => 'Can\'t reach this server';

  @override
  String errorServerUnreachable(String school) {
    return 'Can\'t reach $school. Check your Wi-Fi or mobile data and try again.';
  }

  @override
  String get loginHelp => 'Trouble signing in? Contact your school office.';

  @override
  String get secureConnection => 'Secure connection';

  @override
  String get checkIn => 'Check in';

  @override
  String get checkOut => 'Check out';

  @override
  String checkInAll(int count) {
    return 'Check in all ($count)';
  }

  @override
  String checkOutAll(int count) {
    return 'Check out all ($count)';
  }

  @override
  String get statusOnBus => 'On the bus';

  @override
  String get statusAtSchool => 'Reached school';

  @override
  String get statusDroppedOff => 'Dropped off';

  @override
  String checkedInAt(String time) {
    return 'In $time';
  }

  @override
  String checkedOutAt(String time) {
    return 'Out $time';
  }

  @override
  String onBusCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count on the bus',
      one: '1 on the bus',
      zero: 'Nobody on the bus',
    );
    return '$_temp0';
  }

  @override
  String get atSchool => 'At school';

  @override
  String schoolPickupMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count students are still on the bus.',
      one: '1 student is still on the bus.',
    );
    return '$_temp0';
  }

  @override
  String schoolDropMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count students to check in before leaving.',
      one: '1 student to check in before leaving.',
    );
    return '$_temp0';
  }

  @override
  String checkOutAllConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Check out $count students?',
      one: 'Check out 1 student?',
    );
    return '$_temp0';
  }

  @override
  String get checkOutAllConfirmMessage =>
      'Guardians will be told their child reached school safely. Do this only at school.';

  @override
  String checkInAllConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Check in $count students?',
      one: 'Check in 1 student?',
    );
    return '$_temp0';
  }

  @override
  String get checkInAllConfirmMessage =>
      'Guardians will be told their child is on the bus.';

  @override
  String get endRunningTripFirst => 'End the running trip first';

  @override
  String get backgroundLimitedTitle =>
      'Tracking may stop if the phone closes the app';

  @override
  String get backgroundLimitedMessage =>
      'Allow location \"All the time\" and turn off battery optimisation, so tracking comes back on its own after a restart.';

  @override
  String get backgroundLimitedFix => 'Fix';

  @override
  String get clockWrongTitle => 'Phone time is wrong';

  @override
  String get clockWrongMessage =>
      'Turn on automatic date & time, otherwise guardians will not see the bus move.';

  @override
  String endTripDropOnBusWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count students are still on the bus.',
      one: '1 student is still on the bus.',
    );
    return '$_temp0';
  }

  @override
  String get heroNextTrip => 'Next trip';

  @override
  String get heroInProgress => 'In progress';

  @override
  String get heroAllDoneTitle => 'All done for today';

  @override
  String get heroAllDoneMessage =>
      'Every trip is completed. Thank you, drive safe!';

  @override
  String get today => 'Today';

  @override
  String tripsDone(int done, int total) {
    return '$done of $total trips done';
  }

  @override
  String get startPickup => 'Start pickup';

  @override
  String get startDrop => 'Start drop';

  @override
  String get continueTripLong => 'Continue trip';

  @override
  String stopsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stops',
      one: '1 stop',
    );
    return '$_temp0';
  }

  @override
  String startsAt(String time) {
    return 'Starts $time';
  }

  @override
  String get openSettingsTooltip => 'Profile and settings';

  @override
  String get elapsed => 'Elapsed';

  @override
  String get marked => 'Marked';

  @override
  String get onBus => 'On bus';

  @override
  String studentsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count students left',
      one: '1 student left',
      zero: 'All students marked',
    );
    return '$_temp0';
  }

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get switchToDark => 'Switch to dark mode';

  @override
  String get switchToLight => 'Switch to light mode';

  @override
  String get account => 'Account';

  @override
  String get filterAll => 'All';

  @override
  String get filterWaiting => 'Waiting';

  @override
  String get filterDone => 'Done';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingGetStarted => 'Get started';

  @override
  String get onboardingTitle1 => 'Every route.\nRight on time.';

  @override
  String get onboardingBody1 =>
      'Your duties for the day are ready the moment you sign in.';

  @override
  String get onboardingTitle2 => 'Live tracking,\nbuilt in.';

  @override
  String get onboardingBody2 =>
      'The school sees the bus move in real time, even when the signal drops.';

  @override
  String get onboardingTitle3 => 'Every student,\naccounted for.';

  @override
  String get onboardingBody3 =>
      'Check students in and out at each stop with a single tap.';

  @override
  String onboardingStep(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get onboardingChipOnTheWay => 'On the way';

  @override
  String get onboardingChipArrived => 'Arrived on time';

  @override
  String get onboardingLive => 'LIVE';

  @override
  String get onboardingNoticeTitle => 'Bus arriving soon';

  @override
  String get onboardingOnBoard => 'on board';

  @override
  String onboardingEtaMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes min away',
      one: '1 min away',
    );
    return '$_temp0';
  }

  @override
  String get onboardingArrivedTitle => 'Arrived at school';

  @override
  String get onboardingArrivedBody => 'Right on time';

  @override
  String get signingIn => 'Signing in…';

  @override
  String get splashStepSession => 'Checking your sign-in…';

  @override
  String get splashStepTrips => 'Loading today\'s trips…';

  @override
  String get splashStepReady => 'All set';

  @override
  String get splashProgress => 'Loading';

  @override
  String get todayStatTrips => 'Trips done';

  @override
  String get todayStatStudents => 'Students';

  @override
  String get todayStatDuties => 'Duties';

  @override
  String get todayBadgeUpcoming => 'Upcoming';

  @override
  String get studentsSheetTitle => 'Students';

  @override
  String get mapUnavailable => 'No map for this route';

  @override
  String get showStudentList => 'Show student list';

  @override
  String get hideStudentList => 'Hide student list';

  @override
  String get settingsDriverRole => 'Driver';

  @override
  String get permissionAllow => 'Allow';

  @override
  String permissionsSummary(int granted, int total) {
    return '$granted of $total allowed';
  }

  @override
  String get permissionsAllSet => 'Everything is set for live tracking';

  @override
  String get permissionsNeedAttention => 'Allow these so GPS keeps sharing';

  @override
  String logoutSubtitle(String name) {
    return 'Signed in as $name';
  }

  @override
  String get chooseCountry => 'Choose your country';

  @override
  String get chooseCity => 'Choose your city';

  @override
  String get chooseSchool => 'Choose your school';

  @override
  String get chooseSchoolIntro => 'Find your school to sign in.';

  @override
  String get changeSchool => 'Change school';

  @override
  String get noCountries => 'No countries available yet';

  @override
  String get noCities => 'No cities in this country yet';

  @override
  String get noSchools => 'No schools in this city yet';

  @override
  String get noMatches => 'No matches found';

  @override
  String get search => 'Search';

  @override
  String stepOf(int step, int total) {
    return 'Step $step of $total';
  }
}
