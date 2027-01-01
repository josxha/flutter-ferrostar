// An example for the terminal.
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:ferrostar/ferrostar.dart';

/// Requests a route from the public demo server of Valhalla and drives it.
Future<void> main() async {
  await Ferrostar.ensureInitialized();
  final route = await _requestRoute(
    from: const GeographicCoordinate(47.6588, 9.1752),
    to: const GeographicCoordinate(47.6779, 9.1733),
  );

  final session = NavigationSession(route: route)
    ..start(_locationAt(route.geometry.first));
  String? spoken;
  for (final point in route.geometry.skip(1)) {
    switch (session.update(_locationAt(point))) {
      case TripNavigating(:final spokenInstruction?, :final progress)
          when spokenInstruction.utteranceId != spoken:
        spoken = spokenInstruction.utteranceId;
        print(
          '${progress.distanceRemaining.round()} m left: '
          '${spokenInstruction.text}',
        );
      case TripNavigating():
        break;
      case TripComplete(:final summary):
        print('Arrived after ${summary.distanceTraveled.round()} m.');
    }
    if (session.state is TripComplete) break;
  }
  session.dispose();
}

Future<NavigationRoute> _requestRoute({
  required GeographicCoordinate from,
  required GeographicCoordinate to,
}) async {
  final client = HttpClient();
  final request = await client.postUrl(
    Uri.parse('https://valhalla1.openstreetmap.de/route'),
  );
  request.write(
    jsonEncode({
      'locations': [
        {'lat': from.lat, 'lon': from.lng},
        {'lat': to.lat, 'lon': to.lng},
      ],
      'costing': 'auto',
      'format': 'osrm',
      'banner_instructions': true,
      'voice_instructions': true,
    }),
  );
  final response = await request.close();
  final body = await response.transform(utf8.decoder).join();
  client.close();
  return NavigationRoute.parseOsrm(body).first;
}

/// In an app, this comes from the GPS of the device.
UserLocation _locationAt(GeographicCoordinate coordinate) => UserLocation(
  coordinate: coordinate,
  horizontalAccuracy: 5,
  timestamp: DateTime.now(),
);
