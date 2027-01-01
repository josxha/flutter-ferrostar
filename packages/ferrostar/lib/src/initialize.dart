import 'package:ferrostar/src/bindings.dart' as bindings;
import 'package:ferrostar/src/exception.dart';

/// Loads the engine.
abstract final class Ferrostar {
  /// Must match `ABI_VERSION` in `rust/src/lib.rs`.
  static const _abiVersion = 1;

  static Future<void>? _initialized;

  /// Loads the engine. Await it before using the other classes.
  ///
  /// This downloads the WebAssembly module on web and is quick on every other
  /// platform. Calling it again returns the same future, unless loading
  /// failed: then it tries again.
  ///
  /// The files of the module are part of the package, and Flutter and the
  /// Dart web tools serve them. Set [webModule] to the URL of
  /// `ferrostar_dart.js` if you host them elsewhere. A relative URL is
  /// resolved against the base URL of the page. `ferrostar_dart_bg.wasm` has
  /// to be next to it.
  static Future<void> ensureInitialized({Uri? webModule}) =>
      _initialized ??= _load(webModule);

  static Future<void> _load(Uri? webModule) async {
    try {
      await bindings.load(webModule);
      final version = bindings.abiVersion();
      if (version != _abiVersion) {
        throw FerrostarException(
          'The loaded engine has version $version of the interface, but this '
          'package needs version $_abiVersion. Rebuild the app, and clear '
          'cached copies of the web files.',
        );
      }
    } on Object {
      _initialized = null;
      rethrow;
    }
  }
}
