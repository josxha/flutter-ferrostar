# flutter-ferrostar

Turn-by-turn navigation for Dart and Flutter with the
[Ferrostar](https://github.com/stadiamaps/ferrostar) engine.

[Try the example app](https://josxha.github.io/flutter-ferrostar/)

| Package                                            | Content                                                                 | Needs          |
|----------------------------------------------------|-------------------------------------------------------------------------|----------------|
| [ferrostar](packages/ferrostar/)                   | The engine: routes, trip state, simulated drives                        | Dart           |
| [flutter_ferrostar](packages/flutter_ferrostar/)   | Navigation controller with rerouting, and widgets for any map           | Flutter        |
| [maplibre_ferrostar](packages/maplibre_ferrostar/) | The navigation on a MapLibre map: route, user, camera and the widgets   | `maplibre` 0.5 |

Each package exports the one before it, so an app needs only one of them.

The [example app](example/) uses all of them. It plans routes with the public
servers of FOSSGIS, which are for light use only. Read their
[terms of use](https://www.fossgis.de/arbeitsgruppen/osm-server/nutzungsbedingungen/)
before you use them in your app.
