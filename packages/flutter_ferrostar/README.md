# flutter_ferrostar

Turn-by-turn navigation widgets for Flutter with the
[Ferrostar](https://github.com/stadiamaps/ferrostar) engine, for any map.

This is a community package. It is not made by the authors of Ferrostar.
For a complete navigation on a MapLibre map, use
[maplibre_ferrostar](https://pub.dev/packages/maplibre_ferrostar).

[Try the example app](https://josxha.github.io/flutter-ferrostar/)

<p>
  <img src="../../docs/screenshots/navigation.webp" width="240" alt="Navigation through a roundabout">
</p>

_© [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors,
[VersaTiles](https://versatiles.org)_

## Navigate

`NavigationController` follows a route with a stream of locations:

```dart
import 'package:flutter_ferrostar/flutter_ferrostar.dart';

final controller = NavigationController(
  // Called when the user leaves the route.
  requestRoute: (from, waypoints) async {
    final response = await requestFromMyRoutingService(from, waypoints);
    return NavigationRoute.parseOsrm(response).first;
  },
  // Called once for each instruction, for a text-to-speech engine.
  onSpokenInstruction: (instruction) => myVoice.speak(instruction.text),
);

await controller.start(route: route, locations: locations);
```

Use `simulateDrive(route)` as the locations to try it without moving.
[ferrostar](https://pub.dev/packages/ferrostar) explains routes and the
configuration.

## Widgets

- `NavigationOverlay`: everything above the map, in a layout for phones and one
  for wide screens. `NavigationOverlay.coveredBy` tells how much of the map it
  covers.
- `InstructionBanner`: the next maneuver with its distance and lanes.
- `TripProgressBar`: the time of arrival, and the time and distance left.
- `ManeuverIcon` and `LaneGuidance`: the arrows on their own.

They need no design library. `NavigationStyle` sets the colors and the text
style. Extend `NavigationLabels` to translate the texts, and set its `units`
for miles and feet.

## What your app does

The package does not request routes, read the GPS, speak, or keep running in the
background. The
[example app](https://github.com/josxha/flutter-ferrostar/tree/main/example)
shows how to do the first three with `http`, `geolocator` and `flutter_tts`.
