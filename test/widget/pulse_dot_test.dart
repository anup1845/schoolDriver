import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:school_driver/core/widgets/pulse_dot.dart';

Widget _dot(Object beat) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(
    child: PulseDot(color: const Color(0xFF00AA00), beat: beat),
  ),
);

void main() {
  // A forever animation on the trip screen kept Android redrawing the map
  // 60 times a second until the app stopped responding. With a beat the dot
  // must settle: pumpAndSettle times out on a repeating animation.
  testWidgets('a beating dot pulses once per beat, then rests', (tester) async {
    await tester.pumpWidget(_dot(1));
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pumpWidget(_dot(2));
    expect(tester.hasRunningAnimations, isTrue, reason: 'new beat pulses');
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pumpWidget(_dot(2));
    expect(tester.hasRunningAnimations, isFalse, reason: 'same beat: still');
  });
}
