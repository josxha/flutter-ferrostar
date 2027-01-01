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

CI publishes it to
<https://josxha.github.io/flutter-ferrostar/>.

<p>
  <img src="../docs/screenshots/start.webp" width="176" alt="Options before the start">
  <img src="../docs/screenshots/wide.webp" width="541" alt="Navigation on a wide screen">
</p>

_© [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors,
[VersaTiles](https://versatiles.org), [OpenFreeMap](https://openfreemap.org)_

```bash
../tool/build_web.sh   # once, Flutter needs its files on every platform
flutter run
```

- `lib/start_page.dart`: the options. `lib/trip_options.dart` lists the routes,
  maps, services and languages.
- `lib/routing.dart`: requests routes from the public Valhalla and OSRM servers
  of FOSSGIS, and keeps them in memory. Volunteers run the servers
  for light use. Their
  [terms](https://www.fossgis.de/arbeitsgruppen/osm-server/nutzungsbedingungen/)
  allow an average of 10 requests per minute over all users of an app, and
  commercial use only where routing is not an essential part of it. They ask for
  the attribution, a link to <https://www.openstreetmap.org/fixthemap> and an
  email address of the operator on the website. An app for navigation should use
  its own server or a paid service.
  OSRM returns no texts, so the app writes the instructions itself and has no
  voice for them.
- `lib/device_locations.dart`: the locations of `geolocator`.
- `lib/voice.dart`: speaks with the best voice of the browser or the device.
- `lib/navigation_page.dart`: the navigation with rerouting and a voice.

`assets/salzburg.json` is a response of the Valhalla server, made from
[OpenStreetMap](https://www.openstreetmap.org/copyright) data (ODbL).
