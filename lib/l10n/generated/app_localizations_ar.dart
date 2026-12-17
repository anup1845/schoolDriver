// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'سائق المدرسة';

  @override
  String get splashTagline => 'رحلات آمنة كل يوم';

  @override
  String get loginTitle => 'مرحبًا بعودتك أيها السائق';

  @override
  String get loginSubtitle => 'سجّل الدخول لعرض مهامك وبدء رحلتك.';

  @override
  String get emailOrUsername => 'البريد الإلكتروني أو اسم المستخدم';

  @override
  String get password => 'كلمة المرور';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get fieldRequired => 'هذا الحقل مطلوب';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get hidePassword => 'إخفاء كلمة المرور';

  @override
  String get goodMorning => 'صباح الخير';

  @override
  String get goodAfternoon => 'مساء الخير';

  @override
  String get goodEvening => 'مساء الخير';

  @override
  String get todaysDuties => 'مهام اليوم';

  @override
  String get noSchedulesTitle => 'لا توجد مهام اليوم';

  @override
  String get noSchedulesMessage =>
      'لا توجد جداول مخصصة لك اليوم. اسحب للأسفل للتحديث.';

  @override
  String studentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طالب',
      many: '$count طالبًا',
      few: '$count طلاب',
      two: 'طالبان',
      one: 'طالب واحد',
      zero: 'لا يوجد طلاب',
    );
    return '$_temp0';
  }

  @override
  String get pickup => 'الذهاب';

  @override
  String get drop => 'العودة';

  @override
  String get pickupTrip => 'رحلة الذهاب';

  @override
  String get dropTrip => 'رحلة العودة';

  @override
  String get statusPending => 'قيد الانتظار';

  @override
  String get statusRunning => 'جارية';

  @override
  String get statusCompleted => 'مكتملة';

  @override
  String get startTrip => 'ابدأ';

  @override
  String get continueTrip => 'متابعة';

  @override
  String get tripInProgress => 'رحلة جارية';

  @override
  String get tripInProgressSubtitle => 'اضغط للعودة إلى رحلتك الجارية';

  @override
  String get open => 'فتح';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get cancel => 'إلغاء';

  @override
  String get start => 'ابدأ';

  @override
  String get done => 'تم';

  @override
  String get allow => 'سماح';

  @override
  String get notNow => 'ليس الآن';

  @override
  String get openSettings => 'فتح الإعدادات';

  @override
  String get errorNetwork =>
      'لا يوجد اتصال بالإنترنت. تحقق من الشبكة وحاول مرة أخرى.';

  @override
  String get errorServer => 'حدث خطأ في الخادم. حاول مرة أخرى.';

  @override
  String get errorUnknown => 'حدث خطأ ما. حاول مرة أخرى.';

  @override
  String get errorSessionExpired => 'انتهت جلستك. يرجى تسجيل الدخول مرة أخرى.';

  @override
  String get errorAccessDenied =>
      'تم رفض الوصول. يرجى تسجيل الدخول بحساب سائق.';

  @override
  String startTripConfirmTitle(String type) {
    return 'بدء $type؟';
  }

  @override
  String get startTripConfirmMessage =>
      'ستتم مشاركة موقع الحافلة مباشرةً مع المدرسة حتى تنهي الرحلة.';

  @override
  String get permissionLocationTitle => 'مطلوب الوصول إلى الموقع';

  @override
  String get permissionLocationMessage =>
      'لمشاركة موقع الحافلة، اسمح بالوصول إلى الموقع \"طوال الوقت\". لا يمكن تتبع الرحلة بدونه.';

  @override
  String get permissionDeniedForever =>
      'إذن الموقع محظور. افتح الإعدادات واسمح بالموقع \"طوال الوقت\".';

  @override
  String get permissionWhileInUseOnly =>
      'الموقع مسموح فقط أثناء فتح التطبيق. اختر \"السماح طوال الوقت\" ليستمر التتبع عند إطفاء الشاشة.';

  @override
  String get locationServiceDisabled =>
      'خدمات الموقع متوقفة. شغّلها لتتبع الرحلة.';

  @override
  String get batteryTitle => 'اجعل التتبع موثوقًا';

  @override
  String get batteryMessage =>
      'أوقف تحسين البطارية لهذا التطبيق ليستمر GPS في العمل أثناء إطفاء الشاشة.';

  @override
  String studentsMarked(int marked, int total) {
    return 'تم تسجيل $marked / $total طالب';
  }

  @override
  String get endTrip => 'إنهاء الرحلة';

  @override
  String get endTripConfirmTitle => 'إنهاء هذه الرحلة؟';

  @override
  String get endTripConfirmMessage => 'ستتوقف مشاركة GPS لهذه الرحلة.';

  @override
  String endTripUnmarkedWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلاب لم يُسجَّلوا بعد.',
      one: 'طالب واحد لم يُسجَّل بعد.',
    );
    return '$_temp0';
  }

  @override
  String get absent => 'غائب';

  @override
  String get notRidingToday => 'لن يركب اليوم';

  @override
  String get change => 'تغيير';

  @override
  String absentSheetTitle(String name) {
    return 'تسجيل غياب $name';
  }

  @override
  String get absentNoteHint => 'أضف ملاحظة (اختياري)';

  @override
  String get absentReasonNotAtStop => 'ليس في المحطة';

  @override
  String get absentReasonGuardianInformed => 'أبلغ ولي الأمر';

  @override
  String get absentReasonSick => 'مريض';

  @override
  String get markAbsent => 'تسجيل غياب';

  @override
  String get searchStudents => 'ابحث عن طالب';

  @override
  String get noStudentsTitle => 'لا يوجد طلاب في هذه الرحلة';

  @override
  String noSearchResults(String query) {
    return 'لا يوجد طلاب مطابقون لـ \"$query\"';
  }

  @override
  String get callGuardian => 'اتصل بولي الأمر';

  @override
  String stopNumber(int number) {
    return 'المحطة $number';
  }

  @override
  String rollNo(String roll) {
    return 'رقم $roll';
  }

  @override
  String leftCount(int count) {
    return 'متبقٍ $count';
  }

  @override
  String get gpsLive => 'GPS مباشر';

  @override
  String get gpsStarting => 'جارٍ تشغيل GPS…';

  @override
  String get gpsWaiting => 'بانتظار إشارة GPS';

  @override
  String gpsOffline(int count) {
    return 'غير متصل · $count نقطة محفوظة';
  }

  @override
  String get gpsPermissionMissing => 'إذن الموقع غير متوفر';

  @override
  String get gpsStopped => 'تم إيقاف GPS';

  @override
  String lastSync(String time) {
    return 'آخر مزامنة $time';
  }

  @override
  String tripStartedAt(String time) {
    return 'بدأت $time';
  }

  @override
  String get centerOnBus => 'توسيط على الحافلة';

  @override
  String get showMap => 'إظهار الخريطة';

  @override
  String get hideMap => 'إخفاء الخريطة';

  @override
  String get tripEndedTitle => 'اكتملت الرحلة';

  @override
  String get tripEndedMessage => 'عمل رائع! تم إيقاف مشاركة GPS.';

  @override
  String get unmarkedTitle => 'افحص الحافلة';

  @override
  String get unmarkedMessage =>
      'لم يتم تسجيل هؤلاء الطلاب. يرجى فحص الحافلة قبل المغادرة:';

  @override
  String get tripEndedByServer =>
      'هذه الرحلة لم تعد جارية. تم إيقاف مشاركة GPS.';

  @override
  String get sos => 'طوارئ';

  @override
  String get sosTitle => 'نداء طوارئ';

  @override
  String get sosDescription =>
      'سيتم تنبيه موظفي المدرسة فورًا مع موقعك الحالي.';

  @override
  String get sosMessageHint => 'ماذا حدث؟ (اختياري)';

  @override
  String get sosHoldToSend => 'اضغط مطولًا لمدة ثانيتين للإرسال';

  @override
  String get sosSending => 'جارٍ إرسال نداء الطوارئ…';

  @override
  String get sosSent => 'تم إرسال نداء الطوارئ. تم تنبيه موظفي المدرسة.';

  @override
  String get settings => 'الإعدادات';

  @override
  String get language => 'اللغة';

  @override
  String get english => 'English';

  @override
  String get arabic => 'العربية';

  @override
  String get permissions => 'الأذونات';

  @override
  String get locationAlways => 'الموقع: طوال الوقت';

  @override
  String get batteryOptimization => 'تحسين البطارية متوقف';

  @override
  String get notifications => 'الإشعارات';

  @override
  String get granted => 'مسموح';

  @override
  String get notGranted => 'غير مسموح';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get logoutConfirm => 'تسجيل الخروج من هذا الجهاز؟';

  @override
  String get logoutTripRunningWarning =>
      'هناك رحلة جارية. تسجيل الخروج يوقف مشاركة GPS.';

  @override
  String get routeMap => 'خريطة المسار';

  @override
  String get roadRouteUnavailable =>
      'مسار الطرق غير متاح، يتم عرض خطوط مستقيمة';

  @override
  String get fullScreenMap => 'خريطة بملء الشاشة';

  @override
  String get showWholeRoute => 'عرض المسار كاملًا';

  @override
  String get loginHeadline => 'جاهز لمسار اليوم؟';

  @override
  String get connectionOk => 'الخادم متاح';

  @override
  String get connectionFailed => 'تعذر الوصول إلى هذا الخادم';

  @override
  String errorServerUnreachable(String school) {
    return 'تعذر الوصول إلى $school. تحقق من Wi-Fi أو بيانات الجوال وحاول مرة أخرى.';
  }

  @override
  String get loginHelp =>
      'هل تواجه مشكلة في تسجيل الدخول؟ تواصل مع إدارة المدرسة.';

  @override
  String get secureConnection => 'اتصال آمن';

  @override
  String get checkIn => 'تسجيل صعود';

  @override
  String get checkOut => 'تسجيل نزول';

  @override
  String checkInAll(int count) {
    return 'صعود الجميع ($count)';
  }

  @override
  String checkOutAll(int count) {
    return 'نزول الجميع ($count)';
  }

  @override
  String get statusOnBus => 'في الحافلة';

  @override
  String get statusAtSchool => 'وصل إلى المدرسة';

  @override
  String get statusDroppedOff => 'نزل في محطته';

  @override
  String checkedInAt(String time) {
    return 'صعود $time';
  }

  @override
  String checkedOutAt(String time) {
    return 'نزول $time';
  }

  @override
  String onBusCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count في الحافلة',
      one: 'طالب واحد في الحافلة',
      zero: 'لا أحد في الحافلة',
    );
    return '$_temp0';
  }

  @override
  String get atSchool => 'في المدرسة';

  @override
  String schoolPickupMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلاب ما زالوا في الحافلة.',
      one: 'طالب واحد ما زال في الحافلة.',
    );
    return '$_temp0';
  }

  @override
  String schoolDropMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلاب يجب تسجيل صعودهم قبل المغادرة.',
      one: 'طالب واحد يجب تسجيل صعوده قبل المغادرة.',
    );
    return '$_temp0';
  }

  @override
  String checkOutAllConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تسجيل نزول $count طلاب؟',
      one: 'تسجيل نزول طالب واحد؟',
    );
    return '$_temp0';
  }

  @override
  String get checkOutAllConfirmMessage =>
      'سيتم إبلاغ أولياء الأمور بأن أبناءهم وصلوا إلى المدرسة بأمان. افعل ذلك في المدرسة فقط.';

  @override
  String checkInAllConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تسجيل صعود $count طلاب؟',
      one: 'تسجيل صعود طالب واحد؟',
    );
    return '$_temp0';
  }

  @override
  String get checkInAllConfirmMessage =>
      'سيتم إبلاغ أولياء الأمور بأن أبناءهم في الحافلة.';

  @override
  String get endRunningTripFirst => 'أنهِ الرحلة الجارية أولًا';

  @override
  String get backgroundLimitedTitle =>
      'قد يتوقف التتبع إذا أغلق الهاتف التطبيق';

  @override
  String get backgroundLimitedMessage =>
      'اسمح بالموقع \"طوال الوقت\" وأوقف تحسين البطارية، ليعود التتبع تلقائيًا بعد إعادة التشغيل.';

  @override
  String get backgroundLimitedFix => 'إصلاح';

  @override
  String get clockWrongTitle => 'وقت الهاتف غير صحيح';

  @override
  String get clockWrongMessage =>
      'فعّل التاريخ والوقت التلقائيين، وإلا فلن يرى أولياء الأمور حركة الحافلة.';

  @override
  String endTripDropOnBusWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلاب ما زالوا في الحافلة.',
      one: 'طالب واحد ما زال في الحافلة.',
    );
    return '$_temp0';
  }

  @override
  String get heroNextTrip => 'الرحلة التالية';

  @override
  String get heroInProgress => 'جارية الآن';

  @override
  String get heroAllDoneTitle => 'انتهت رحلات اليوم';

  @override
  String get heroAllDoneMessage => 'اكتملت جميع الرحلات. شكرًا لك، قُد بأمان!';

  @override
  String get today => 'اليوم';

  @override
  String tripsDone(int done, int total) {
    return '$done من $total رحلات مكتملة';
  }

  @override
  String get startPickup => 'ابدأ رحلة الذهاب';

  @override
  String get startDrop => 'ابدأ رحلة العودة';

  @override
  String get continueTripLong => 'متابعة الرحلة';

  @override
  String stopsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count محطات',
      one: 'محطة واحدة',
    );
    return '$_temp0';
  }

  @override
  String startsAt(String time) {
    return 'تبدأ $time';
  }

  @override
  String get openSettingsTooltip => 'الملف الشخصي والإعدادات';

  @override
  String get elapsed => 'المدة';

  @override
  String get marked => 'مسجّل';

  @override
  String get onBus => 'في الحافلة';

  @override
  String studentsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقي $count طلاب',
      one: 'بقي طالب واحد',
      zero: 'تم تسجيل جميع الطلاب',
    );
    return '$_temp0';
  }

  @override
  String get appearance => 'المظهر';

  @override
  String get themeSystem => 'النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get switchToDark => 'التبديل إلى الوضع الداكن';

  @override
  String get switchToLight => 'التبديل إلى الوضع الفاتح';

  @override
  String get account => 'الحساب';

  @override
  String get filterAll => 'الكل';

  @override
  String get filterWaiting => 'بانتظار';

  @override
  String get filterDone => 'تم';

  @override
  String get onboardingSkip => 'تخطي';

  @override
  String get onboardingNext => 'التالي';

  @override
  String get onboardingGetStarted => 'ابدأ الآن';

  @override
  String get onboardingTitle1 => 'كل مسار.\nفي موعده تمامًا.';

  @override
  String get onboardingBody1 => 'مهامك لليوم جاهزة بمجرد تسجيل الدخول.';

  @override
  String get onboardingTitle2 => 'تتبّع مباشر\nمدمج.';

  @override
  String get onboardingBody2 =>
      'ترى المدرسة الحافلة تتحرك لحظة بلحظة، حتى عند ضعف الإشارة.';

  @override
  String get onboardingTitle3 => 'كل طالب\nفي مكانه.';

  @override
  String get onboardingBody3 =>
      'سجّل صعود الطلاب ونزولهم في كل محطة بلمسة واحدة.';

  @override
  String onboardingStep(int current, int total) {
    return 'الخطوة $current من $total';
  }

  @override
  String get onboardingChipOnTheWay => 'في الطريق';

  @override
  String get onboardingChipArrived => 'وصل في الموعد';

  @override
  String get onboardingLive => 'مباشر';

  @override
  String get onboardingNoticeTitle => 'الحافلة تقترب';

  @override
  String get onboardingOnBoard => 'على متن الحافلة';

  @override
  String onboardingEtaMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'على بعد $minutes دقيقة',
      few: 'على بعد $minutes دقائق',
      two: 'على بعد دقيقتين',
      one: 'على بعد دقيقة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get onboardingArrivedTitle => 'وصلت إلى المدرسة';

  @override
  String get onboardingArrivedBody => 'في الموعد تمامًا';

  @override
  String get signingIn => 'جارٍ تسجيل الدخول…';

  @override
  String get splashStepSession => 'جارٍ التحقق من تسجيل الدخول…';

  @override
  String get splashStepTrips => 'جارٍ تحميل رحلات اليوم…';

  @override
  String get splashStepReady => 'كل شيء جاهز';

  @override
  String get splashProgress => 'جارٍ التحميل';

  @override
  String get todayStatTrips => 'رحلات منجزة';

  @override
  String get todayStatStudents => 'الطلاب';

  @override
  String get todayStatDuties => 'المهام';

  @override
  String get todayBadgeUpcoming => 'قادمة';

  @override
  String get studentsSheetTitle => 'الطلاب';

  @override
  String get mapUnavailable => 'لا توجد خريطة لهذا المسار';

  @override
  String get showStudentList => 'عرض قائمة الطلاب';

  @override
  String get hideStudentList => 'إخفاء قائمة الطلاب';

  @override
  String get settingsDriverRole => 'سائق';

  @override
  String get permissionAllow => 'سماح';

  @override
  String permissionsSummary(int granted, int total) {
    return '$granted من $total مسموح';
  }

  @override
  String get permissionsAllSet => 'كل شيء جاهز للتتبع المباشر';

  @override
  String get permissionsNeedAttention => 'اسمح بها ليستمر إرسال الموقع';

  @override
  String logoutSubtitle(String name) {
    return 'مسجّل الدخول باسم $name';
  }

  @override
  String get chooseCountry => 'اختر بلدك';

  @override
  String get chooseCity => 'اختر مدينتك';

  @override
  String get chooseSchool => 'اختر مدرستك';

  @override
  String get chooseSchoolIntro => 'ابحث عن مدرستك لتسجيل الدخول.';

  @override
  String get changeSchool => 'تغيير المدرسة';

  @override
  String get noCountries => 'لا توجد بلدان متاحة بعد';

  @override
  String get noCities => 'لا توجد مدن في هذا البلد بعد';

  @override
  String get noSchools => 'لا توجد مدارس في هذه المدينة بعد';

  @override
  String get noMatches => 'لا توجد نتائج';

  @override
  String get search => 'بحث';

  @override
  String stepOf(int step, int total) {
    return 'الخطوة $step من $total';
  }
}
