import 'package:flutter_ferrostar/flutter_ferrostar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_ferrostar/src/user_motion.dart';

void main() {
  // About 111 m to the north, then 111 m to the east.
  const start = GeographicCoordinate(0, 0);
  const corner = GeographicCoordinate(0.001, 0);
  const end = GeographicCoordinate(0.001, 0.001);

  test('moves around the corner instead of across it', () {
    final path = _path([start, corner, end]);
    final motion = UserMotion()
      ..moveTo(
        _location(start),
        shown: null,
        progress: 1,
        path: path,
        distance: 0,
      );
    expect(motion.at(1)?.heading, closeTo(0, 0.1));
    motion.moveTo(
      _location(end),
      shown: motion.at(1),
      progress: 1,
      path: path,
      distance: 222.4,
    );
    final before = motion.at(0.25)!;
    expect(before.position.lng, 0);
    expect(before.position.lat, closeTo(0.0005, 1e-6));
    expect(before.heading, closeTo(0, 0.1));
    // From 5 m before the corner to 15 m after it.
    expect(motion.at(0.5)!.heading, closeTo(71.6, 0.5));
    final after = motion.at(0.75)!;
    expect(after.position.lat, closeTo(0.001, 1e-6));
    expect(after.position.lng, closeTo(0.0005, 1e-6));
    expect(after.heading, closeTo(90, 0.1));
  });

  test('moves straight on and turns the shorter way without the route', () {
    final motion = UserMotion()
      ..moveTo(_location(start, 350), shown: null, progress: 1);
    motion.moveTo(_location(end, 20), shown: motion.at(1), progress: 1);
    final pose = motion.at(0.5)!;
    expect(pose.position.lat, closeTo(0.0005, 1e-9));
    expect(pose.position.lng, closeTo(0.0005, 1e-9));
    expect(pose.heading, closeTo(5, 1e-9));
  });
}

UserLocation _location(GeographicCoordinate coordinate, [double? course]) =>
    UserLocation(
      coordinate: coordinate,
      horizontalAccuracy: 5,
      timestamp: DateTime(2027),
      course: course,
    );

RoutePath _path(List<GeographicCoordinate> points) => RoutePath(
  NavigationRoute(
    geometry: points,
    bounds: BoundingBox(southWest: points.first, northEast: points.last),
    distance: 222.4,
    waypoints: const [],
    steps: [
      // As a routing service returns it: one step to the corner, one after it.
      for (var i = 0; i + 1 < points.length; i++)
        RouteStep(
          geometry: points.sublist(i, i + 2),
          distance: 111.2,
          duration: 10,
          instruction: '',
        ),
    ],
  ),
);
