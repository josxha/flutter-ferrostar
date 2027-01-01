import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:ferrostar/src/exception.dart';

// The JavaScript API of rust/src/web.rs.

/// Flutter serves the files as assets, the Dart web tools under `packages/`.
const _defaultModule = bool.fromEnvironment('dart.library.ui')
    ? 'assets/packages/ferrostar/lib/assets/ferrostar_dart.js'
    : 'packages/ferrostar/assets/ferrostar_dart.js';

extension type _Module(JSObject _) implements JSObject {
  @JS('default')
  external JSPromise initialize();
  external int abiVersion();
  external String parseOsrm(String response, int polylinePrecision);
}

extension type _Session(JSObject _) implements JSObject {
  external String start(String location);
  external String update(String location);
  external String advance();
  external void free();
}

@JS('document.baseURI')
external String get _baseUri;

_Module? _loadedModule;

_Module get _module =>
    _loadedModule ??
    (throw StateError('Await Ferrostar.ensureInitialized() first.'));

Future<void> load(Uri? webModule) async {
  final url = Uri.parse(_baseUri).resolve('${webModule ?? _defaultModule}');
  try {
    final module = _Module(await importModule('$url'.toJS).toDart);
    await module.initialize().toDart;
    _loadedModule = module;
  } on Object catch (error) {
    throw FerrostarException('Could not load $url: $error');
  }
}

int abiVersion() => _module.abiVersion();

String parseOsrm(String response, int polylinePrecision) {
  final module = _module;
  return _call(() => module.parseOsrm(response, polylinePrecision));
}

final class SessionHandle {
  factory SessionHandle(String route, String config) {
    final constructor = _module.getProperty<JSFunction>('Session'.toJS);
    return SessionHandle._(
      _call(() => constructor.callAsConstructor(route.toJS, config.toJS)),
    );
  }

  SessionHandle._(this._session);

  final _Session _session;

  String start(String location) => _call(() => _session.start(location));

  String update(String location) => _call(() => _session.update(location));

  // dart2wasm allows no tear-offs of external members.
  // ignore: unnecessary_lambdas
  String advance() => _call(() => _session.advance());

  void dispose() => _session.free();
}

/// Runs [body] and turns the JavaScript error of a failure into an exception.
T _call<T>(T Function() body) {
  try {
    return body();
  } on Object catch (error) {
    throw FerrostarException('$error'.replaceFirst('Error: ', ''));
  }
}
