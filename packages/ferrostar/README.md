# ferrostar

Turn-by-turn navigation for Dart and Flutter, powered by
[Ferrostar](https://github.com/stadiamaps/ferrostar), a navigation engine
written in Rust.

Give it a route and the locations of the user. It tells you the remaining
distance and time, what to show and say, when the next step starts, and when
the user left the route.

This is a community package. It is not made by the authors of Ferrostar.

## Platforms

Android, iOS, macOS, Windows, Linux and web, with Dart 3.13 or Flutter 3.47
and newer. The package does not depend on Flutter.

## Usage

```dart
import 'package:ferrostar/ferrostar.dart';

await Ferrostar.ensureInitialized();

// The response of a routing service in the OSRM format.
final route = NavigationRoute.parseOsrm(response).first;

final session = NavigationSession(route: route)..start(firstLocation);

// For every location of the user:
switch (session.update(location)) {
  case TripNavigating(:final progress, :final deviation):
    if (deviation is OffRoute) {
      // Request a new route and create a new session.
    }
    print('${progress.distanceRemaining} m left');
  case TripComplete():
    session.dispose();
}
```

See [the example](example/ferrostar_example.dart) for a whole trip, including
the request to a routing service.

### Routes

`NavigationRoute.parseOsrm` reads the format of OSRM, Valhalla
(`"format": "osrm"`), Mapbox and GraphHopper (`navigate` API). Ask the service
for banner and voice instructions, otherwise the route has none. You can also
create a `NavigationRoute` yourself.

`TripNavigating.annotation` has the speed limit and other data of the road, if
the service sends annotations.

### Configuration

`NavigationConfig` decides when a step or a waypoint is done and when the user
is off the route. The defaults suit driving. For walking, try:

```dart
NavigationConfig(
  stepAdvance: .distanceEntryAndSnappedExit(
    distanceToEndOfStep: 10,
    distanceAfterEndOfStep: 3,
  ),
  deviationTracking: .staticThreshold(maxAcceptableDeviation: 25),
)
```

### Try it without moving

`simulateDrive(route)` is a stream of locations along the route.

### What your app does

The package does not request routes, read the GPS, speak, draw a map or keep
running in the background. In Flutter,
[flutter_ferrostar](../flutter_ferrostar/) adds widgets and
rerouting, and
[maplibre_ferrostar](../maplibre_ferrostar/) a map.

## Web

Flutter bundles the WebAssembly module (about 850 kB, 290 kB compressed) in web
apps, and `Ferrostar.ensureInitialized` downloads it. Call it only when the
user starts the navigation if you want to keep the start of your app small.

## Installation

The package is not on pub.dev, [and this is why](../../README.md). To try it,
clone the repository, build the WebAssembly module once with
`tool/build_web.sh`, and depend on the package by its path. The library is built
from source, so install [rustup](https://rustup.rs) and add this to the
`pubspec.yaml` of your app or workspace:

```yaml
hooks:
  user_defines:
    ferrostar:
      local_build: true
```
