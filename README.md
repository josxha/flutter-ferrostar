# flutter-ferrostar

An experiment: turn-by-turn navigation for Dart and Flutter with the
[Ferrostar](https://github.com/stadiamaps/ferrostar) engine, which is written in
Rust.

**It works, but it will not be published on pub.dev.** A new navigation engine
in pure Dart will follow in its own repository. It takes some ideas from
Ferrostar, but it is not Ferrostar, so it will have another name. This page
compares the ways to use Ferrostar from Dart.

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

## Ways to use Ferrostar from Dart

The goal was one Dart API for Android, iOS, macOS, Windows, Linux and web, with
all features of Ferrostar.

|                                                                       | Native | Web | Written by hand               | Suits                                   |
|-----------------------------------------------------------------------|--------|-----|-------------------------------|-----------------------------------------|
| [Own bindings](#own-bindings)                                         | yes    | yes | Rust functions, Dart classes  | A small API on all platforms            |
| [uniffi-dart](#uniffi-dart)                                           | yes    | no  | Almost nothing                | Crates with UniFFI, in apps without web |
| [flutter_rust_bridge](#flutter_rust_bridge)                           | yes    | yes | A Rust API made for Dart      | Your own Rust code in a Flutter app     |
| [Port to Dart](#port-to-dart)                                         | yes    | yes | The engine                    | Logic that is small enough to rewrite   |

### Own bindings

These packages use them. A small Rust crate wraps Ferrostar. Dart calls it with
`dart:ffi` on native platforms and through JavaScript on web, and both sides
exchange JSON.

Advantages:

- The same Rust and Dart code works on native platforms and web.
- The Dart API has the names, classes and docs that we want.
- Only the data that changes crosses the border. With 150 steps left, a location
  update takes about 0.6 ms.
- Callbacks from Rust to Dart return their result at once.

Limitations:

- Each feature needs a function in Rust, and classes with JSON code in Dart.
- The compiler does not check that the JSON of both sides matches. Some names
  even differ between native platforms and web, such as `endpoint_url` and
  `endpointUrl`.
- New features of Ferrostar stay unnoticed until somebody adds them.

### uniffi-dart

[uniffi-dart](https://github.com/Uniffi-Dart/uniffi-dart) generates Dart code
for crates that use UniFFI. Ferrostar does, for its Swift and Kotlin packages.

Advantages:

- It covers everything that Ferrostar offers to Swift and Kotlin, and new
  features come with the next run of the generator.
- It needs no Rust code of our own.
- Data arrives as typed Dart classes, and errors as typed exceptions.
- Dart classes can implement interfaces of Rust, for example for an own off-route
  check. Rust gets their result at once.

Limitations:

- [It does not support web](https://github.com/Uniffi-Dart/uniffi-dart/issues/106),
  and Ferrostar does not compile for WebAssembly with UniFFI turned on.
- It is experimental. The code for Ferrostar needs small fixes before it
  compiles.
- Every call copies all of its data. Ferrostar passes the whole trip state in and
  out, so an update with 150 steps left takes about 5.9 ms.
- The Dart code has no docs, and names such as `NavigatingTripState`. A package
  would put its own API on top.

### flutter_rust_bridge

[flutter_rust_bridge](https://github.com/fzyzcjy/flutter_rust_bridge) generates
the code between Dart and Rust from normal Rust code.

Advantages:

- One generator for native platforms and web.
- It is mature, well documented and a Flutter Favorite.
- It supports async functions and streams, and takes over the docs from Rust.

Limitations:

- It is made for Rust code that is written for it. It can read other crates, but
  the types of Ferrostar are too complex for that: most of them become objects
  without readable fields, and the code does not compile.
- It therefore needs a Rust API of our own, with a copy of most types of
  Ferrostar.
- Callbacks to Dart are always async. Ferrostar needs the result of an off-route
  check at once.
- By default, the web build needs nightly Rust and shared memory. The web server
  then has to send special headers, which GitHub Pages can't do.

### All ways with Rust

They share some costs:

- Every platform and processor needs its own library. An app downloads it or
  builds it with Rust.
- The library adds about 0.8 MB to an app on Linux. Web needs a WebAssembly
  module of 0.85 MB (0.3 MB compressed), which loads before the first use.
- Debugging stops at the border between Dart and Rust.

### Port to Dart

We rewrote the navigation controller with its default settings in about 180 lines
of Dart: snapping, progress, step changes, arrival, off-route checks and
instructions.

Advantages:

- The same code runs on all platforms, without libraries, a WebAssembly module or
  a build hook.
- An app can replace any part with a Dart class, and debug all of it.
- It gives the same results. In 42,195 location updates on one route, with random
  errors of up to about 90 m in each direction, all steps, instructions and
  off-route results were the same. Positions differed by less than 1 mm.
- It is fast. An update took 44 µs, and 144 µs with our own bindings.

Limitations:

- Fixes and features of Ferrostar have to be ported by hand.
- It is no longer the code that other apps with Ferrostar use and test.
- The rest of the engine still has to be written, for example the parser for
  routes.

We used Ferrostar 0.61, uniffi-dart 0.2.1 and flutter_rust_bridge 2.13 in January
2027. All times are from a Linux desktop with compiled Dart code.

## Conclusion

Most of the work and the complexity came from the connection between Dart and
Rust, not from the navigation. The engine is small, and Dart is fast enough for
it. In pure Dart, the same code runs on all platforms, without native libraries,
a WebAssembly module or a build hook, and an app can replace any part of it
with a Dart class.

The price is that improvements of Ferrostar no longer arrive with an update.

Ferrostar itself is a good choice for native Android and iOS apps and for the
web. Thanks to its authors for the work we could build on and learn from.
