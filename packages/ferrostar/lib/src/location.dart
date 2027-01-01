import 'dart:math';

import 'package:ferrostar/src/json.dart';
import 'package:meta/meta.dart';

/// A position on the earth in WGS 84 degrees.
@immutable
final class const GeographicCoordinate(
  /// The latitude.
  final double lat,

  /// The longitude.
  final double lng,
) {
  /// Reads the JSON that [toJson] writes.
  factory fromJson(Json json) =>
      GeographicCoordinate(json.number('lat'), json.number('lng'));

  /// The JSON of the engine.
  Json toJson() => {'lat': lat, 'lng': lng};

  /// The distance to [other] in meters, on a sphere.
  double distanceTo(GeographicCoordinate other) {
    const radians = pi / 180;
    final sinLat = sin((other.lat - lat) * radians / 2);
    final sinLng = sin((other.lng - lng) * radians / 2);
    final h =
        sinLat * sinLat +
        cos(lat * radians) * cos(other.lat * radians) * sinLng * sinLng;
    return 2 * 6371008.8 * asin(min(1, sqrt(h)));
  }

  @override
  bool operator ==(Object other) =>
      other is GeographicCoordinate && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);

  @override
  String toString() => 'GeographicCoordinate($lat, $lng)';
}

/// A rectangle around a part of the map.
final class const BoundingBox({
  /// The south-west corner.
  required final GeographicCoordinate southWest,

  /// The north-east corner.
  required final GeographicCoordinate northEast,
}) {
  /// Reads the JSON that [toJson] writes.
  factory fromJson(Json json) => BoundingBox(
    southWest: .fromJson(json.object('sw')),
    northEast: .fromJson(json.object('ne')),
  );

  /// The JSON of the engine.
  Json toJson() => {'sw': southWest.toJson(), 'ne': northEast.toJson()};
}

/// A location of the user, as the GPS of the device reports it.
///
/// Leave [course] and [speed] out if the device doesn't know them. Some
/// platforms report `-1` or `NaN` then.
final class const UserLocation({
  /// Where the user is.
  required final GeographicCoordinate coordinate,

  /// The radius in meters that the user is in.
  required final double horizontalAccuracy,

  /// When the device measured the location.
  required final DateTime timestamp,

  /// The direction of travel in degrees, clockwise from north.
  final double? course,

  /// The accuracy of [course] in degrees.
  final double? courseAccuracy,

  /// The speed in meters per second.
  final double? speed,

  /// The accuracy of [speed] in meters per second.
  final double? speedAccuracy,
}) {
  /// Reads the JSON that [toJson] writes.
  factory fromJson(Json json) {
    final course = json.objectOrNull('courseOverGround');
    final speed = json.objectOrNull('speed');
    return UserLocation(
      coordinate: .fromJson(json.object('coordinates')),
      horizontalAccuracy: json.number('horizontalAccuracy'),
      timestamp: .fromMillisecondsSinceEpoch(
        json.integer('timestamp'),
        isUtc: true,
      ),
      course: course?.number('degrees'),
      courseAccuracy: course?.numberOrNull('accuracy'),
      speed: speed?.number('value'),
      speedAccuracy: speed?.numberOrNull('accuracy'),
    );
  }

  /// The JSON of the engine. It stores [course] and [courseAccuracy] in whole
  /// degrees.
  Json toJson() => {
    'coordinates': coordinate.toJson(),
    'horizontalAccuracy': horizontalAccuracy,
    'timestamp': timestamp.millisecondsSinceEpoch,
    'courseOverGround': switch (course) {
      null => null,
      final course => {
        'degrees': course.round() % 360,
        'accuracy': courseAccuracy?.round(),
      },
    },
    'speed': switch (speed) {
      null => null,
      final speed => {'value': speed, 'accuracy': speedAccuracy},
    },
  };
}
