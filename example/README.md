# Example app

Plans a route and navigates along it. Before the start, choose:

- an example route, or your own start and destination. The start can be your
  location.
- car, bicycle or walking
- a simulation with its speed, or GPS
- the map: VersaTiles Colorful or Dark, OpenFreeMap Liberty, or the imagery of
  Mapterhorn on 3D terrain
- the routing service: Valhalla or OSRM
- the language of the instructions and the voice, with Valhalla

[Try it in your browser](https://josxha.github.io/flutter-ferrostar/)

<p>
  <img src="screenshots/start.webp" width="176" alt="Options before the start">
  <img src="../packages/maplibre_ferrostar/screenshots/wide.webp" width="541" alt="Navigation on a wide screen">
</p>

_© [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors,
[VersaTiles](https://versatiles.org), [OpenFreeMap](https://openfreemap.org)_

## Run it

```bash
../tool/build_web.sh   # once, needs rustup, also for other platforms than web
flutter run
```

## Routing servers

The app uses the public Valhalla and OSRM servers of FOSSGIS, which volunteers
run for light use. Their
[terms of use](https://www.fossgis.de/arbeitsgruppen/osm-server/nutzungsbedingungen/)
allow an average of 10 requests per minute over all users of an app, and
commercial use only where routing is not an essential part of it. Use your own
server or a paid service in an app for navigation.

The instructions have no voice with OSRM, as it returns no texts.

The routes are made from
[OpenStreetMap](https://www.openstreetmap.org/copyright) data (ODbL).
