# flutter-ferrostar

Turn-by-turn navigation for Dart and Flutter with the
[Ferrostar](https://github.com/stadiamaps/ferrostar) engine.

[Try the example app](https://josxha.github.io/flutter-ferrostar/)

<p>
  <img src="docs/screenshots/start.webp" width="240" alt="Options before the start">
  <img src="docs/screenshots/navigation.webp" width="240" alt="Navigation through a roundabout">
  <img src="docs/screenshots/terrain.webp" width="240" alt="Navigation on imagery with 3D terrain">
</p>

_© [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors, [VersaTiles](https://versatiles.org),
[Mapterhorn](https://mapterhorn.com/attribution)_

| Package                                            | Content                                                                 | Needs          |
|----------------------------------------------------|-------------------------------------------------------------------------|----------------|
| [ferrostar](packages/ferrostar/)                   | The engine: routes, trip state, simulated drives                        | Dart           |
| [flutter_ferrostar](packages/flutter_ferrostar/)   | Navigation controller with rerouting, and widgets for any map           | Flutter        |
| [maplibre_ferrostar](packages/maplibre_ferrostar/) | The navigation on a MapLibre map: route, user, camera and the widgets   | `maplibre` 0.5 |

Each package exports the one before it, so an app needs only one of them.

[example](example/) is an app with all of them. It plans routes with the public
servers of FOSSGIS, which are for light use only. Read their
[terms of use](https://www.fossgis.de/arbeitsgruppen/osm-server/nutzungsbedingungen/)
before you use them in your app.

See [AGENTS.md](AGENTS.md) for how the repository works.
