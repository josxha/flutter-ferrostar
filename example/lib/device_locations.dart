import 'package:geolocator/geolocator.dart';
import 'package:maplibre_ferrostar/maplibre_ferrostar.dart';

/// Asks for the permission and returns the locations of the device, or null
/// if the user declined.
Future<Stream<UserLocation>?> requestDeviceLocations() async {
  var permission = await Geolocator.checkPermission();
  if (permission == .denied) permission = await Geolocator.requestPermission();
  if (permission != .always && permission != .whileInUse) return null;
  return Geolocator.getPositionStream(
    locationSettings: const LocationSettings(accuracy: .bestForNavigation),
  ).map((position) => position.toUserLocation());
}

/// The location of the device, or null if the user declined.
Future<GeographicCoordinate?> requestDeviceLocation() async {
  final locations = await requestDeviceLocations();
  return locations == null
      ? null
      : (await Geolocator.getCurrentPosition()).toUserLocation().coordinate;
}

extension on Position {
  UserLocation toUserLocation() => UserLocation(
    coordinate: GeographicCoordinate(latitude, longitude),
    horizontalAccuracy: accuracy,
    timestamp: timestamp,
    // Platforms report 0 or -1 if they don't know the course.
    course: speed > 0 && heading >= 0 ? heading : null,
    speed: speed >= 0 ? speed : null,
  );
}
