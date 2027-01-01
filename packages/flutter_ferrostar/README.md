# flutter_ferrostar

Turn-by-turn navigation widgets for Flutter with the
[Ferrostar](https://github.com/stadiamaps/ferrostar) engine, for any map.

This is a community package. It is not made by the authors of Ferrostar.
For a complete navigation on a MapLibre map, use
[maplibre_ferrostar](https://pub.dev/packages/maplibre_ferrostar).

[Try the example app](https://josxha.github.io/flutter-ferrostar/)

<p>
  <img src="screenshots/navigation.webp" width="240" alt="Navigation through a roundabout">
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

### Rerouting

The controller calls `requestRoute` when the user leaves the route, at most
every 10 seconds and only after the user moved 50 m. Change that with
`rerouteInterval` and `rerouteDistance`, and decide yourself with
`shouldReroute`. `requestRoute` can also ask the user which route to take, or
return null to keep the current one.

`replaceRoute` changes the route during the trip, for example to add a stop.
`advanceToNextStep` goes on to the next step by hand.

## Widgets

- `NavigationOverlay`: everything above the map, in a layout for phones and one
  for wide screens. `NavigationOverlay.coveredBy` tells how much of the map it
  covers.
- `InstructionBanner`: the next maneuver with its distance and lanes. A tap shows
  the `StepList` with the maneuvers after it.
- `SpeedLimitSign`: the speed limit of the road.
- `TripProgressBar`: the time of arrival, and the time and distance left.
- `ManeuverIcon` and `LaneGuidance`: the arrows on their own.

They need no design library. `NavigationStyle` sets the colors and the text
style. Extend `NavigationLabels` to translate the texts, and set its `units`
for miles, feet and mph.

The overlay shows the speed limit if the routing service sends it. Valhalla
does with this in the request:

```json
"filters": {
  "action": "include",
  "attributes": ["shape_attributes.speed_limit"]
}
```

`NavigationStyle(speedLimitDesign: .unitedStates)` shows the American sign, and
null none.

## What your app does

The package does not request routes, read the GPS, speak, or keep running in the
background. The
[example app](https://github.com/josxha/flutter-ferrostar/tree/main/example)
shows how to do the first three with `http`, `geolocator` and `flutter_tts`.
