import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:maplibre_ferrostar/maplibre_ferrostar.dart';

/// How the user travels.
enum TravelMode {
  car('auto', 'Car'),
  bicycle('bicycle', 'Bicycle'),
  walking('pedestrian', 'Walking');

  const new(this.costing, this.label);

  /// The name of Valhalla.
  final String costing;

  final String label;

  /// When a step is done and when the user is off the route.
  NavigationConfig get config => switch (this) {
    .car => NavigationConfig(),
    .bicycle => NavigationConfig(
      stepAdvance: .distanceEntryAndExit(distanceToEndOfStep: 20),
      deviationTracking: .staticThreshold(maxAcceptableDeviation: 30),
    ),
    .walking => NavigationConfig(
      stepAdvance: .distanceEntryAndSnappedExit(
        distanceToEndOfStep: 10,
        distanceAfterEndOfStep: 3,
      ),
      deviationTracking: .staticThreshold(maxAcceptableDeviation: 25),
    ),
  };
}

/// Requests a route from the public Valhalla server of FOSSGIS. It is for
/// demos and light use only: https://valhalla.openstreetmap.de
Future<NavigationRoute?> requestRoute(
  List<GeographicCoordinate> points, {
  TravelMode mode = .car,
  double? course,
}) async {
  // Plain text instead of JSON saves browsers a CORS preflight request.
  final response = await http.post(
    Uri.parse('https://valhalla1.openstreetmap.de/route'),
    body: jsonEncode({
      'locations': [
        for (final (index, point) in points.indexed)
          {
            'lat': point.lat,
            'lon': point.lng,
            // Don't ask a driver to turn around.
            if (index == 0 && course != null) 'heading': course.round() % 360,
          },
      ],
      'costing': mode.costing,
      'format': 'osrm',
      'shape_format': 'polyline6',
      'banner_instructions': true,
      'voice_instructions': true,
    }),
  );
  // The server answers with 400 if there is no road nearby or no way.
  if (response.statusCode == 400) return null;
  if (response.statusCode != 200) {
    throw http.ClientException('Status ${response.statusCode}');
  }
  return NavigationRoute.parseOsrm(utf8.decode(response.bodyBytes)).first;
}

/// A drive through Salzburg, an answer of [requestRoute] from 2027-01-01.
Future<NavigationRoute> loadDemoRoute() async => NavigationRoute.parseOsrm(
  await rootBundle.loadString('assets/salzburg.json'),
).first;
