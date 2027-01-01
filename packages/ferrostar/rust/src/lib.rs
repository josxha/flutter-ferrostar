//! Ferrostar for Dart: JSON strings in, JSON strings out.
//!
//! [`session`] holds everything that is the same on every platform. `native`
//! offers it as a C API for `dart:ffi`, `web` through `wasm-bindgen`.

#[cfg(not(target_arch = "wasm32"))]
mod native;
mod session;
#[cfg(target_arch = "wasm32")]
mod web;

/// Raised with every incompatible change to the functions or the JSON that
/// Dart and Rust exchange. `lib/src/bindings.dart` has the same number.
const ABI_VERSION: u32 = 1;
