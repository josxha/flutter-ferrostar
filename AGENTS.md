# AGENTS.md

Turn-by-turn navigation with Ferrostar for Dart and Flutter, in a Dart pub
workspace.

## Layout

- `packages/ferrostar`: plain Dart, no dependency on Flutter.
  - `rust/`: the crate around the `ferrostar` crate. `session.rs` is shared,
    `native.rs` is the C API, `web.rs` the `wasm-bindgen` API.
  - `lib/src/bindings.dart`: exports `bindings_native.dart` or
    `bindings_web.dart`, which have the same API.
  - `hook/build.dart`: downloads the library listed in `hook/prebuilt.dart`,
    or builds it with `local_build: true`, which this workspace sets.
  - `lib/assets/`: the WebAssembly module, built by `tool/build_web.sh`. Not in
    git, but in the package on pub.dev.
- `packages/flutter_ferrostar`: `NavigationController` and the widgets, for any
  map. No dependency on a map package or a design library.
- `packages/maplibre_ferrostar`: `NavigationLayer` and `NavigationView` on
  `maplibre`.
- `example/`: the app of all packages, published to GitHub Pages by
  `example.yml`. The Flutter packages only have an `example/example.md` that
  links to it.
  - `lib/start_page.dart`, `lib/start_panel.dart`: the options before the start.
    `lib/trip_options.dart` lists the routes, maps, services and languages.
  - `lib/routing.dart`: requests routes from the public servers of FOSSGIS, and
    keeps them in memory. It writes the instructions for OSRM itself.
  - `lib/navigation_page.dart`: the navigation with rerouting.
    `lib/device_locations.dart` has the GPS, `lib/voice.dart` the speech.
  - `assets/salzburg.json`: a response of Valhalla, for the first route and the
    integration test.
- `screenshots/` of the Flutter packages: the images of their README files.
  pub.dev shows them too, as they are in the `pubspec.yaml`.

## Commands

```bash
flutter pub get
dart format .
dart analyze --fatal-infos
cd packages/ferrostar && dart test -p vm                         # needs rustup
tool/build_web.sh              # before the web and Flutter tests, and after a change in rust/
cd packages/ferrostar && dart test -p chrome -c dart2js,dart2wasm
cd packages/flutter_ferrostar && flutter test
cd packages/maplibre_ferrostar && flutter test
cd example && flutter test
cd example && flutter test integration_test/navigation_test.dart -d linux  # or another device
cd example && flutter build web --wasm                           # after tool/build_web.sh
cd packages/ferrostar/rust && cargo fmt && cargo clippy --all-targets -- -D warnings
dart tool/update_license.dart  # after a change of Cargo.lock
```

## Decisions

- **Our own crate with JSON strings in and out, instead of a binding
  generator.** The functions are few, and the same Dart code works with
  `dart:ffi` and JavaScript. A location takes about 0.1 ms.
- **The library returns the number of steps left, not the steps.** Dart has
  the route, and a long one has megabytes of steps.
- **Raise `ABI_VERSION` in `rust/src/lib.rs` and `_abiVersion` in
  `lib/src/initialize.dart` with every incompatible change** of the functions
  or the JSON.
- **The `ferrostar` crate is pinned to an exact version**, because its JSON is
  not a stable API.
- **The WebAssembly module is not in git.** CI builds it for the web tests and
  for the release on pub.dev. A Flutter app that uses the package from git or a
  path has to run `tool/build_web.sh` once, also for other platforms: Flutter
  stops if an asset is missing, and a hook can't build web files.
- **Each package exports the one below it**, so an app needs one dependency and
  one import.
- **GPS, speech and routing requests are not in the packages.** They would add
  plugins that not every app wants. The packages take a stream of locations and
  callbacks, and the example shows an implementation.
- **The user moves as in the Android SDK of Ferrostar**: along the route instead
  of straight from one location to the next, with the direction of the road from
  5 m behind to 15 m ahead for the arrow and the camera. `UserLocationLayer` of
  `maplibre` can't do that, so `NavigationLayer` has its own.
- **The arrow lies flat on the map**, also as on Android. The map turns an
  upright icon by the direction of east on the screen, which is up to 12 degrees
  off at a pitch of 50.
- **Dart 3.13 and Flutter 3.47 are the minimum**, the same as `maplibre`.

## Releasing

1. If the crate changed, raise the version of `rust/Cargo.toml` and push the tag
   `native-v{version}` with it. `native.yml` publishes the libraries. The crate
   has its own version, and stays a `-dev` version as long as the packages are.
2. Run `dart tool/update_prebuilt.dart native-v{version}` and commit
   `hook/prebuilt.dart`.
3. Publish `ferrostar`, then `flutter_ferrostar`, then `maplibre_ferrostar`. The
   first version of each is published by hand, as pub.dev needs the package to
   exist for automated publishing: run `tool/build_web.sh`, then
   `dart pub publish` in each package.

`publish.yml` can publish a package from the tag `{package}-v{version}`, and
builds the WebAssembly module for `ferrostar`. Its tags are commented out until
the packages exist. To turn it on, enable automated publishing on pub.dev with
the tag pattern `{package}-v{{version}}`, then restore the tags.

## Conventions

- Conventional commits (`feat: …`, `fix: …`).
- User-visible changes get an entry in the `CHANGELOG.md` of the package.
- README files are for users of the packages and the app. How the repository is
  organized and works belongs here.
