/// The Rust library, with the same API on every platform. Strings are JSON.
library;

export 'bindings_native.dart' if (dart.library.js_interop) 'bindings_web.dart';
