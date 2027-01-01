import 'dart:async';
import 'dart:math';

import 'package:ferrostar/src/location.dart';
import 'package:ferrostar/src/route.dart';

/// The locations of a drive along [route], one every [interval], for demos
/// and tests. The stream ends at the destination.
///
/// Each step takes as long as its [RouteStep.duration] says, divided by
/// [speedFactor].
Stream<UserLocation> simulateDrive(
  NavigationRoute route, {
  Duration interval = const Duration(seconds: 1),
  double speedFactor = 1,
}) {
  if (interval <= Duration.zero) {
    throw ArgumentError.value(interval, 'interval', 'must be positive');
  }
  if (!(speedFactor > 0 && speedFactor.isFinite)) {
    throw ArgumentError.value(speedFactor, 'speedFactor', 'must be positive');
  }
  final locations = _drive(route, interval, speedFactor).iterator;
  final controller = StreamController<UserLocation>();
  Timer? timer;

  void next() {
    if (locations.moveNext()) {
      controller.add(locations.current);
    } else {
      timer?.cancel();
      unawaited(controller.close());
    }
  }

  void run() => timer = Timer.periodic(interval, (_) => next());

  controller
    ..onListen = () {
      run();
      next();
    }
    ..onPause = (() => timer?.cancel())
    ..onResume = run
    ..onCancel = () => timer?.cancel();
  return controller.stream;
}

Iterable<UserLocation> _drive(
  NavigationRoute route,
  Duration interval,
  double speedFactor,
) sync* {
  final seconds = interval.inMicroseconds / Duration.microsecondsPerSecond;
  // The time until the next location.
  var wait = 0.0;
  UserLocation? last;
  for (final step in route.steps) {
    final speed =
        (step.duration > 0 && step.distance > 0
            ? step.distance / step.duration
            : 10) *
        speedFactor;
    for (var i = 0; i + 1 < step.geometry.length; i++) {
      final from = step.geometry[i];
      final to = step.geometry[i + 1];
      final length = _distance(from, to);
      if (length == 0) continue;
      final course = _course(from, to);
      var driven = wait * speed;
      while (driven < length) {
        final t = driven / length;
        yield last = _location(
          GeographicCoordinate(
            from.lat + (to.lat - from.lat) * t,
            from.lng + (to.lng - from.lng) * t,
          ),
          course,
          speed,
        );
        driven += seconds * speed;
      }
      wait = (driven - length) / speed;
    }
  }
  if (route.geometry.lastOrNull case final end?) {
    yield _location(end, last?.course, 0);
  }
}

UserLocation _location(
  GeographicCoordinate coordinate,
  double? course,
  double speed,
) => UserLocation(
  coordinate: coordinate,
  horizontalAccuracy: 5,
  timestamp: DateTime.now(),
  course: course,
  speed: speed,
);

const double _radians = pi / 180;

/// The distance in meters, on a sphere.
double _distance(GeographicCoordinate a, GeographicCoordinate b) {
  final sinLat = sin((b.lat - a.lat) * _radians / 2);
  final sinLng = sin((b.lng - a.lng) * _radians / 2);
  final h =
      sinLat * sinLat +
      cos(a.lat * _radians) * cos(b.lat * _radians) * sinLng * sinLng;
  return 2 * 6371008.8 * asin(min(1, sqrt(h)));
}

/// The direction from [a] to [b] in degrees, clockwise from north.
double _course(GeographicCoordinate a, GeographicCoordinate b) {
  final lng = (b.lng - a.lng) * _radians;
  final y = sin(lng) * cos(b.lat * _radians);
  final x =
      cos(a.lat * _radians) * sin(b.lat * _radians) -
      sin(a.lat * _radians) * cos(b.lat * _radians) * cos(lng);
  return atan2(y, x) / _radians % 360;
}
