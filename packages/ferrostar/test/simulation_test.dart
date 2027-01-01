import 'package:ferrostar/ferrostar.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  late NavigationRoute route;

  setUpAll(() async {
    await Ferrostar.ensureInitialized();
    route = NavigationRoute.parseOsrm(valhallaResponse).first;
  });

  test('drives the route to the destination', () async {
    final session = NavigationSession(route: route);
    addTearDown(session.dispose);
    final locations = await simulateDrive(
      route,
      interval: const Duration(milliseconds: 1),
      speedFactor: 10000,
    ).toList();

    expect(locations.first.coordinate, route.geometry.first);
    expect(locations.last.coordinate, route.geometry.last);
    session.start(locations.first);
    final states = [
      for (final location in locations.skip(1))
        if (session.state is! TripComplete) session.update(location),
    ];
    expect(states.last, isA<TripComplete>());
    expect(
      states.whereType<TripNavigating>().map((state) => state.deviation),
      everyElement(isA<NoDeviation>()),
    );
    // The time of the route, in steps of 10 seconds.
    final duration = route.steps.fold<double>(0, (s, e) => s + e.duration);
    expect(locations.length, closeTo(duration / 10, 2));
  });

  test('points along the route', () async {
    const from = GeographicCoordinate(0, 0);
    const to = GeographicCoordinate(0, 0.001);
    final location = await simulateDrive(
      const NavigationRoute(
        geometry: [from, to],
        bounds: BoundingBox(southWest: from, northEast: to),
        distance: 111.2,
        waypoints: [],
        steps: [
          RouteStep(
            geometry: [from, to],
            distance: 111.2,
            duration: 10,
            instruction: '',
          ),
        ],
      ),
    ).first;
    expect(location.course, closeTo(90, 1e-6));
    expect(location.speed, closeTo(11.12, 1e-9));
  });

  test('rejects an invalid pace', () {
    expect(() => simulateDrive(route, speedFactor: 0), throwsArgumentError);
    expect(
      () => simulateDrive(route, interval: Duration.zero),
      throwsArgumentError,
    );
  });
}
