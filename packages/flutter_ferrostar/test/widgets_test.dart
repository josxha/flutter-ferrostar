import 'package:flutter/widgets.dart';
import 'package:flutter_ferrostar/flutter_ferrostar.dart';
import 'package:flutter_test/flutter_test.dart';

import 'routes.dart';

void main() {
  late TripState state;

  setUpAll(() async {
    await Ferrostar.ensureInitialized();
    final session = NavigationSession(route: createRoute())
      ..start(locationAt(0, 0));
    state = session.update(locationAt(0.0045, 0));
    session.dispose();
  });

  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    Directionality(
      textDirection: .ltr,
      child: MediaQuery(
        data: const MediaQueryData(alwaysUse24HourFormat: true),
        child: Align(child: child),
      ),
    ),
  );

  testWidgets('InstructionBanner shows the next maneuver', (tester) async {
    await pump(tester, InstructionBanner(state: state));
    expect(find.text('500 m'), findsOne);
    expect(find.text('East Road'), findsOne);
    final icon = tester.widget<ManeuverIcon>(find.byType(ManeuverIcon));
    expect(icon.modifier, ManeuverModifier.right);
    expect(find.byType(LaneGuidance), findsOne);

    await pump(tester, InstructionBanner(state: state, isRerouting: true));
    expect(find.text('Finding a new route'), findsOne);
    await pump(tester, const InstructionBanner(state: null));
    expect(find.text('Waiting for your location'), findsOne);
  });

  testWidgets('InstructionBanner sends the user back to the route', (
    tester,
  ) async {
    final session = NavigationSession(route: createRoute())
      ..start(locationAt(0, 0))
      ..update(locationAt(0, 1));
    addTearDown(session.dispose);
    await pump(
      tester,
      InstructionBanner(state: session.update(locationAt(0, 1))),
    );
    expect(find.text('Return to the route'), findsOne);
  });

  testWidgets('SpeedLimitSign shows the speed in the units of the labels', (
    tester,
  ) async {
    const limit = MaximumSpeed(50, .kilometersPerHour);
    await pump(tester, const SpeedLimitSign(speedLimit: limit));
    expect(find.text('50'), findsOne);
    await pump(
      tester,
      const SpeedLimitSign(
        speedLimit: limit,
        style: NavigationStyle(speedLimitDesign: .unitedStates),
        labels: NavigationLabels(units: .imperial),
      ),
    );
    expect(find.text('31'), findsOne);
    expect(find.text('SPEED\nLIMIT'), findsOne);
  });

  testWidgets('TripProgressBar shows what is left', (tester) async {
    var ended = 0;
    await pump(tester, TripProgressBar(state: state, onEnd: () => ended++));
    expect(find.text('3 min · 1.5 km'), findsOne);
    await tester.tap(find.bySemanticsLabel('End navigation'));
    expect(ended, 1);
  });

  testWidgets('ManeuverIcon paints every maneuver', (tester) async {
    await pump(
      tester,
      Wrap(
        children: [
          for (final type in [null, ...ManeuverType.values])
            for (final modifier in [null, ...ManeuverModifier.values])
              for (final side in DrivingSide.values)
                ManeuverIcon(type: type, modifier: modifier, drivingSide: side),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
  });

  test('NavigationLabels formats distances, durations and times', () {
    const metric = NavigationLabels();
    expect(
      [4, 47, 120, 960, 990, 1049, 9940, 12600].map(
        (m) => metric.distance(m.toDouble()),
      ),
      ['0 m', '50 m', '120 m', '950 m', '1.0 km', '1.0 km', '9.9 km', '13 km'],
    );
    const imperial = NavigationLabels(units: .imperial);
    expect(<double>[30.48, 200, 1609.344].map(imperial.distance), [
      '100 ft',
      '650 ft',
      '1.0 mi',
    ]);
    expect(metric.duration(const Duration(seconds: 61)), '2 min');
    expect(metric.duration(const Duration(minutes: 135)), '2 h 15 min');
    final time = DateTime(2027, 1, 1, 0, 5);
    expect(metric.time(time, use24HourFormat: true), '0:05');
    expect(metric.time(time, use24HourFormat: false), '12:05 AM');
  });
}
