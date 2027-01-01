import 'dart:math';

import 'package:flutter_ferrostar/flutter_ferrostar.dart';

/// Where the user is on the map and the direction of travel in degrees,
/// clockwise from north.
typedef UserPose = ({GeographicCoordinate position, double? heading});

/// The line of a route, to find places on it by their distance in meters from
/// its start.
class RoutePath {
  new(NavigationRoute route) {
    for (final step in route.steps) {
      _steps.add(_points.length);
      for (final point in step.geometry) {
        _distances.add(
          _points.isEmpty ? 0 : _distances.last + _meters(_points.last, point),
        );
        _points.add(point);
      }
    }
  }

  final List<GeographicCoordinate> _points = [];

  /// The distance of each point.
  final List<double> _distances = [];

  /// The index of the first point of each step.
  final List<int> _steps = [];

  /// How far before and after a place [headingAt] looks, as the Android SDK of
  /// Ferrostar does. This rounds corners.
  static const _lookBack = 5.0;
  static const _lookAhead = 15.0;

  /// The distance of the user, or null if the user is not on the route.
  double? distanceOf(TripState? state) {
    if (state is! TripNavigating || state.deviation is! NoDeviation) {
      return null;
    }
    final step = _steps.length - state.remainingSteps.length;
    final segment = state.currentStepGeometryIndex;
    if (segment == null || step < 0 || step >= _steps.length) return null;
    final index = min(_steps[step] + segment, _points.length - 1);
    return _distances[index] +
        _meters(_points[index], state.snappedUserLocation.coordinate);
  }

  GeographicCoordinate positionAt(double distance) {
    // The first point that is farther.
    var low = 0;
    var high = _points.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (_distances[middle] > distance) {
        high = middle;
      } else {
        low = middle + 1;
      }
    }
    if (low == 0) return _points.first;
    if (low == _points.length) return _points.last;
    final start = _distances[low - 1];
    return _between(
      _points[low - 1],
      _points[low],
      (distance - start) / (_distances[low] - start),
    );
  }

  /// The direction of the road, or null where the route turns back.
  double? headingAt(double distance) {
    final (x, y) = _vector(
      positionAt(distance - _lookBack),
      positionAt(distance + _lookAhead),
    );
    if (x * x + y * y < 1) return null;
    return atan2(x, y) * 180 / pi % 360;
  }
}

/// Moves the user from one location to the next. It goes along the road while
/// the user follows the route, and straight on otherwise.
class UserMotion {
  RoutePath? _path;
  double? _fromDistance;
  double? _toDistance;
  UserPose? _from;
  UserPose? _to;

  /// Starts to move to [location] from [shown], which [at] returned last.
  ///
  /// [distance] is the one of the user on [path], or null if the user is not
  /// on it.
  void moveTo(
    UserLocation location, {
    required UserPose? shown,
    required double progress,
    RoutePath? path,
    double? distance,
  }) {
    _fromDistance = path == _path ? _distanceAt(progress) : null;
    _path = path;
    _toDistance = distance;
    _from = shown;
    _to = (
      position: location.coordinate,
      heading:
          (distance == null ? null : path?.headingAt(distance)) ??
          location.course ??
          shown?.heading,
    );
  }

  /// Where the user is at [progress] of the way, from 0 to 1.
  UserPose? at(double progress) {
    final to = _to;
    final from = _from;
    if (to == null || from == null) return to;
    final heading = switch ((from.heading, to.heading)) {
      (final a?, final b?) => (a + turn(a, b) * progress) % 360,
      (_, final b) => b,
    };
    if (_path case final path?) {
      if (_distanceAt(progress) case final distance?) {
        return (
          position: path.positionAt(distance),
          heading: path.headingAt(distance) ?? heading,
        );
      }
    }
    return (
      position: _between(from.position, to.position, progress),
      heading: heading,
    );
  }

  double? _distanceAt(double progress) =>
      switch ((_fromDistance, _toDistance)) {
        // Never back, which only an inaccurate location would do.
        (final from?, final to?) => from + max(0, to - from) * progress,
        // The user just came to the route.
        (_, final to?) when progress == 1 => to,
        _ => null,
      };
}

/// The shorter turn from one heading to another, from -180 to 180 degrees.
double turn(double from, double to) => (to - from + 180) % 360 - 180;

GeographicCoordinate _between(
  GeographicCoordinate a,
  GeographicCoordinate b,
  double t,
) => GeographicCoordinate(
  a.lat + (b.lat - a.lat) * t,
  (a.lng + turn(a.lng, b.lng) * t + 180) % 360 - 180,
);

double _meters(GeographicCoordinate a, GeographicCoordinate b) {
  final (x, y) = _vector(a, b);
  return sqrt(x * x + y * y);
}

/// The way from [a] to the near [b] in meters to the east and north.
(double, double) _vector(GeographicCoordinate a, GeographicCoordinate b) {
  const metersPerDegree = 6371008.8 * pi / 180;
  return (
    turn(a.lng, b.lng) * metersPerDegree * cos((a.lat + b.lat) * pi / 360),
    (b.lat - a.lat) * metersPerDegree,
  );
}
