import 'package:flutter_ferrostar/flutter_ferrostar.dart';

/// A route that goes 1 km north and then 1 km east, from [lng].
NavigationRoute createRoute({double lng = 0}) {
  final start = GeographicCoordinate(0, lng);
  final corner = GeographicCoordinate(0.009, lng);
  final end = GeographicCoordinate(0.009, lng + 0.009);
  return NavigationRoute(
    geometry: [start, corner, end],
    bounds: BoundingBox(southWest: start, northEast: end),
    distance: 2000,
    waypoints: [
      Waypoint(coordinate: start),
      Waypoint(coordinate: end),
    ],
    steps: [
      RouteStep(
        geometry: [start, corner],
        distance: 1000,
        duration: 100,
        instruction: 'Go north',
        annotations: const ['{"maxspeed":{"speed":50,"unit":"km/h"}}'],
        roadName: 'North Road',
        visualInstructions: const [
          VisualInstruction(
            primary: VisualInstructionContent(
              text: 'East Road',
              maneuverType: .turn,
              maneuverModifier: .right,
            ),
            sub: VisualInstructionContent(
              text: '',
              lanes: [
                LaneInfo(active: false, directions: ['left', 'straight']),
                LaneInfo(
                  active: true,
                  directions: ['straight', 'right'],
                  activeDirection: 'right',
                ),
              ],
            ),
            triggerDistanceBeforeManeuver: 1000,
          ),
        ],
        spokenInstructions: [
          SpokenInstruction(
            text: 'Go north on North Road.',
            triggerDistanceBeforeManeuver: 1000,
            utteranceId: '00000000-0000-4000-8000-00000000000${lng.round()}',
          ),
        ],
      ),
      RouteStep(
        geometry: [corner, end],
        distance: 1000,
        duration: 100,
        instruction: 'Turn right',
        roadName: 'East Road',
      ),
      RouteStep(
        geometry: [end, end],
        distance: 0,
        duration: 0,
        instruction: 'Arrive',
      ),
    ],
  );
}

/// A location at [lat] and [lng].
UserLocation locationAt(double lat, double lng) => UserLocation(
  coordinate: GeographicCoordinate(lat, lng),
  horizontalAccuracy: 5,
  timestamp: DateTime.utc(2027),
);
