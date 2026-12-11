import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:school_driver/core/theme/app_colors.dart';
import 'package:school_driver/data/models/route_student.dart';
import 'package:school_driver/data/models/trip_type.dart';
import 'package:school_driver/features/trip/trip_view_model.dart';
import 'package:school_driver/features/trip/widgets/school_action_card.dart';
import 'package:school_driver/features/trip/widgets/stop_section.dart';
import 'package:school_driver/l10n/generated/app_localizations.dart';

RouteStudent student(int id, BoardingStatus status, {bool notRiding = false}) =>
    RouteStudent(
      studentId: id,
      fullName: 'Student Number $id With A Long Name',
      rollNo: '$id',
      className: 'Morning Class',
      section: 'Section 1',
      stoppageId: 1,
      status: status,
      checkInAt: status == BoardingStatus.none ? null : DateTime(2026, 1, 1, 7),
      checkOutAt: status == BoardingStatus.checkedOut
          ? DateTime(2026, 1, 1, 8)
          : null,
      shortNote: status == BoardingStatus.absent ? 'Not at the stop' : null,
      notRiding: notRiding,
      guardianNote: notRiding ? 'Doctor visit' : null,
      guardianPhone: '0123456789',
    );

void main() {
  final actions = <(int, StudentAction)>[];
  final stopActions = <StudentAction>[];

  Widget app(Locale locale, TripType type) {
    final group = StopGroup(
      stopId: 1,
      name: 'Shyamoli',
      position: 1,
      type: type,
      students: [
        student(1, BoardingStatus.none),
        student(2, BoardingStatus.none, notRiding: true),
        student(3, BoardingStatus.checkedIn),
        student(4, BoardingStatus.checkedOut),
        student(5, BoardingStatus.absent),
      ],
    );
    return MaterialApp(
      locale: locale,
      theme: ThemeData(extensions: const [StatusColors.light]),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: ListView(
          children: [
            SchoolActionCard(
              action: StudentAction.checkOut,
              count: 12,
              busy: false,
              schoolName: 'Gulshan 1 Campus',
              onPressed: () {},
            ),
            const ClockWarningBanner(),
            StopSection(
              group: group,
              isLast: false,
              isMarking: (_) => false,
              markingStop: null,
              onAction: (s, a) => actions.add((s.studentId, a)),
              onStopAction: stopActions.add,
            ),
          ],
        ),
      ),
    );
  }

  setUp(() {
    actions.clear();
    stopActions.clear();
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final type in TripType.values) {
      testWidgets(
        'renders every status at 320 px (${locale.languageCode}, ${type.name})',
        (t) async {
          t.view.physicalSize = const Size(320, 4000);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          await t.pumpWidget(app(locale, type));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('pickup stop offers check-in for the stop and per student', (
    t,
  ) async {
    t.view.physicalSize = const Size(400, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(app(const Locale('en'), TripType.pickup));
    await t.pumpAndSettle();

    // One pending rider (not-riding student 2 is left out).
    expect(find.text('Check in all (1)'), findsOneWidget);
    expect(find.text('Check out all (1)'), findsNothing);
    await t.tap(find.text('Check in all (1)'));
    expect(stopActions, [StudentAction.checkIn]);

    // Student 3 is on the bus: one "Check out" button.
    expect(find.textContaining('On the bus'), findsOneWidget);
    expect(find.textContaining('Reached school'), findsOneWidget);
    expect(find.textContaining('Not at the stop'), findsOneWidget);
    expect(find.textContaining('Doctor visit'), findsOneWidget);
  });

  testWidgets('drop stop offers check-out for the stop', (t) async {
    t.view.physicalSize = const Size(400, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(app(const Locale('en'), TripType.drop));
    await t.pumpAndSettle();
    expect(find.text('Check out all (1)'), findsOneWidget);
    expect(find.text('Check in all (1)'), findsNothing);
    expect(find.textContaining('Dropped off'), findsOneWidget);
  });

  testWidgets('Change reveals the other actions of a marked student', (
    t,
  ) async {
    t.view.physicalSize = const Size(400, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(app(const Locale('en'), TripType.drop));
    await t.pumpAndSettle();

    // Absent student 5 is the last tile: its "Change" is the last one.
    await t.tap(find.text('Change').last);
    await t.pumpAndSettle();
    final tile = find.byKey(const ValueKey(5));
    // The status line still says "Absent"; the button must be gone.
    expect(
      find.descendant(
        of: tile,
        matching: find.widgetWithText(ButtonStyleButton, 'Absent'),
      ),
      findsNothing,
      reason: 'the current status is not offered again',
    );
    await t.tap(find.descendant(of: tile, matching: find.text('Check in')));
    expect(actions, [(5, StudentAction.checkIn)]);
  });
}
