# flutter-ferrostar

An experiment: turn-by-turn navigation for Dart and Flutter with the
[Ferrostar](https://github.com/stadiamaps/ferrostar) engine, which is written in
Rust.

**It works, but it will not be published on pub.dev.** A new navigation engine
in pure Dart will follow in its own repository. It takes some ideas from
Ferrostar, but it is not Ferrostar, so it will have another name. This page
sums up what we tried and why.

[Try the example app](https://josxha.github.io/flutter-ferrostar/)

This is a community project. It is not made by the authors of Ferrostar.

## What works

| Package                                            | Content                                                               | Needs          |
|----------------------------------------------------|-----------------------------------------------------------------------|----------------|
| [ferrostar](packages/ferrostar/)                   | The engine: routes, trip state, simulated drives                      | Dart           |
| [flutter_ferrostar](packages/flutter_ferrostar/)   | Navigation controller with rerouting, and widgets for any map         | Flutter        |
| [maplibre_ferrostar](packages/maplibre_ferrostar/) | The navigation on a MapLibre map: route, user, camera and the widgets | `maplibre` 0.5 |

The [example app](example/) uses all of them. It
plans routes with the public servers of FOSSGIS, which are for light use only.
Read their
[terms of use](https://www.fossgis.de/arbeitsgruppen/osm-server/nutzungsbedingungen/)
before you use them in your app.

The packages do not cover all of Ferrostar. Resuming a trip, recordings, the
requests for Valhalla and GraphHopper, your own off-route check and the offset
of the simulation are missing.

## What we tried

The goal was one Dart API for Android, iOS, macOS, Windows, Linux and web, with
all features of Ferrostar. We tested with Ferrostar 0.61 in January 2027.

| Way to use Ferrostar                                                              | Native | Web | Result                                                            |
|-----------------------------------------------------------------------------------|--------|-----|-------------------------------------------------------------------|
| Our own bindings, with JSON between Dart and Rust                                 | yes    | yes | Used here. Works, but every feature needs code in Rust and Dart   |
| [uniffi-dart](https://github.com/Uniffi-Dart/uniffi-dart) 0.2.1                   | yes    | no  | Generates everything, after fixes. No web                         |
| [flutter_rust_bridge](https://github.com/fzyzcjy/flutter_rust_bridge) 2.13        | no     | no  | The code generated from the Ferrostar crate does not compile      |
| A port of the navigation controller to Dart                                       | yes    | yes | Same results as Rust, without any binding                         |

### Our own bindings

A small Rust crate wraps Ferrostar. Dart calls it with `dart:ffi` on native
platforms and with JavaScript and WebAssembly on web, and both sides exchange
JSON.

- It is the only way we found to use the Rust code on native platforms and web.
- Dart needs its own classes and JSON code for all data of Ferrostar.
- A few JSON names differ between native and web, such as `endpoint_url` and
  `endpointUrl`. The compiler does not notice that.
- Every platform needs a prebuilt library, which a build hook downloads and
  checks. Web needs a WebAssembly module.
- The library adds about 0.8 MB on Linux, and the module 0.85 MB on web
  (0.3 MB compressed).

### uniffi-dart

Ferrostar uses UniFFI for its Swift and Kotlin bindings, so this was the obvious
candidate. It calls itself experimental.

- It generated bindings for all that Ferrostar exports with UniFFI. They had 8
  compile errors, which we fixed by hand.
- After that, all we tried worked: recording, resuming, route requests, the
  simulation offset, errors, and callbacks in Dart.
- [It does not support web](https://github.com/Uniffi-Dart/uniffi-dart/issues/106).
  Ferrostar also does not compile for WebAssembly with UniFFI turned on.
- Each location update copies all remaining steps in both directions. With 150
  steps left, one update took 5.9 ms, and 0.6 ms with our own bindings.
- The generated code has no doc comments.

### flutter_rust_bridge

It supports native platforms and web in general. We let it read the Ferrostar
crate directly.

- The generator crashed on one type of Ferrostar. After we changed that type,
  the generated Rust and Dart code did not compile.
- Most types became objects without readable fields, for example the trip state.
  Avoiding that needs a copy of these types in Rust.
- Callbacks to Dart are always asynchronous, but Ferrostar needs the result of
  an off-route check at once.
- By default, its web build needs nightly Rust and shared memory, so the web
  server has to send special headers. GitHub Pages can't do that.

### A port to Dart

We ported the navigation controller with its default settings to Dart, in about
180 lines: snapping, progress, step changes, arrival, off-route checks and
instructions.

- We compared it with Rust in 42,195 location updates on one route, with random
  errors of up to about 90 m in each direction. Steps, instructions, waypoints and off-route
  results were always the same. Distances and positions differed by less than
  1 mm.
- An update took 44 µs, and 144 µs with our own bindings.

All times are from a Linux desktop with compiled Dart code.

## Conclusion

Most of the work and the complexity came from the connection between Dart and
Rust, not from the navigation. The engine is small, and Dart is fast enough for
it. In pure Dart, the same code runs on all platforms, without native libraries,
a WebAssembly module or a build hook, and an app can replace any part of it
with a Dart class.

The price is that improvements of Ferrostar no longer arrive with an update.

Ferrostar itself is a good choice for native Android and iOS apps and for the
web. Thanks to its authors for the work we could build on and learn from.
