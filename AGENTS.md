# AGENTS.md

Dart bindings for Ferrostar, in a Dart pub workspace.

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

## Commands

```bash
dart pub get
dart format .
dart analyze --fatal-infos
cd packages/ferrostar && dart test -p vm                         # needs rustup
tool/build_web.sh              # before the web tests, and after a change in rust/
cd packages/ferrostar && dart test -p chrome -c dart2js,dart2wasm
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
  for the release on pub.dev. An app that uses the package from git or a path
  has to run `tool/build_web.sh` for web, because a hook can't build web files.
- **Dart 3.13 and Flutter 3.47 are the minimum**, the same as `maplibre`.

## Releasing

1. If the crate changed, push the tag `native-v{version}` with the version of
   `rust/Cargo.toml`. `native.yml` publishes the libraries.
2. Run `dart tool/update_prebuilt.dart native-v{version}` and commit
   `hook/prebuilt.dart`.
3. Push the tag `ferrostar-v{version}` with the version of
   `packages/ferrostar/pubspec.yaml`. `publish.yml` builds the WebAssembly
   module and publishes the package. This needs automated publishing with the
   tag pattern `ferrostar-v{{version}}` on pub.dev, which is only possible once
   the package exists. Publish the first version by hand: run
   `tool/build_web.sh`, then `dart pub publish` in `packages/ferrostar`.

## Conventions

- Conventional commits (`feat: …`, `fix: …`).
- User-visible changes get an entry in the `CHANGELOG.md` of the package.
