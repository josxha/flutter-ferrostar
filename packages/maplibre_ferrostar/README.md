# maplibre_ferrostar

Turn-by-turn navigation for Flutter with the
[Ferrostar](https://github.com/stadiamaps/ferrostar) engine on a
[MapLibre](https://pub.dev/packages/maplibre) map.

This is a community package. It is not made by the authors of Ferrostar.

[Try the example app](https://josxha.github.io/flutter-ferrostar/)

<p>
  <img src="../../docs/screenshots/navigation.webp" width="240" alt="Navigation through a roundabout">
  <img src="../../docs/screenshots/terrain.webp" width="240" alt="Navigation on imagery with 3D terrain">
</p>

_© [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors, [VersaTiles](https://versatiles.org),
[Mapterhorn](https://mapterhorn.com/attribution)_

## Usage

Set up [maplibre](https://pub.dev/packages/maplibre) for your platforms, then:

```dart
import 'package:maplibre_ferrostar/maplibre_ferrostar.dart';

// The response of a routing service in the OSRM format.
await Ferrostar.ensureInitialized();
final route = NavigationRoute.parseOsrm(response).first;

final controller = NavigationController();
await controller.start(route: route, locations: simulateDrive(route));

// In a build method:
NavigationView(
  controller: controller,
  mapStyle: const .url(
    'https://tiles.versatiles.org/assets/styles/colorful/style.json',
  ),
  onEnd: () => Navigator.of(context).pop(),
)
```

Pass the locations of the device instead of `simulateDrive` for a real trip.
[flutter_ferrostar](https://pub.dev/packages/flutter_ferrostar) explains
rerouting, the voice, colors and translations. This package exports it.

## Your own map

`NavigationLayer` draws the route and the user in a `MapLibreMap` of your own,
and moves its camera:

```dart
MapLibreMap(
  options: myOptions,
  children: [
    NavigationLayer(
      controller: controller,
      camera: camera, // following, overview or free
      onCameraChanged: (value) => setState(() => camera = value),
    ),
  ],
)
```

## Importing maplibre too

Both packages have a class `UserLocation`, so hide one of them:

```dart
import 'package:maplibre/maplibre.dart' hide UserLocation;
```
