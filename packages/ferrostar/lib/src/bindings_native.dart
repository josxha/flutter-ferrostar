import 'dart:ffi';

import 'package:ferrostar/src/exception.dart';
import 'package:ffi/ffi.dart';

// The C API of rust/src/native.rs.

typedef _Error = Pointer<Pointer<Utf8>>;

@Native<Uint32 Function()>(symbol: 'ferrostar_abi_version')
external int abiVersion();

@Native<Pointer<Utf8> Function(Pointer<Utf8>, Uint32, _Error)>(
  symbol: 'ferrostar_parse_osrm',
)
external Pointer<Utf8> _parseOsrm(
  Pointer<Utf8> response,
  int polylinePrecision,
  _Error error,
);

@Native<Pointer<Void> Function(Pointer<Utf8>, Pointer<Utf8>, _Error)>(
  symbol: 'ferrostar_session_new',
)
external Pointer<Void> _sessionNew(
  Pointer<Utf8> route,
  Pointer<Utf8> config,
  _Error error,
);

@Native<Pointer<Utf8> Function(Pointer<Void>, Pointer<Utf8>, _Error)>(
  symbol: 'ferrostar_session_start',
)
external Pointer<Utf8> _sessionStart(
  Pointer<Void> session,
  Pointer<Utf8> location,
  _Error error,
);

@Native<Pointer<Utf8> Function(Pointer<Void>, Pointer<Utf8>, _Error)>(
  symbol: 'ferrostar_session_update',
)
external Pointer<Utf8> _sessionUpdate(
  Pointer<Void> session,
  Pointer<Utf8> location,
  _Error error,
);

@Native<Pointer<Utf8> Function(Pointer<Void>, _Error)>(
  symbol: 'ferrostar_session_advance',
)
external Pointer<Utf8> _sessionAdvance(Pointer<Void> session, _Error error);

@Native<Void Function(Pointer<Void>)>(symbol: 'ferrostar_session_free')
external void _sessionFree(Pointer<Void> session);

@Native<Void Function(Pointer<Utf8>)>(symbol: 'ferrostar_string_free')
external void _stringFree(Pointer<Utf8> string);

/// Nothing to load: the build hook bundles the library with the app.
Future<void> load(Uri? webModule) async {}

String parseOsrm(String response, int polylinePrecision) => _call(
  (arena, error) => _takeString(
    _parseOsrm(
      response.toNativeUtf8(allocator: arena),
      polylinePrecision,
      error,
    ),
  ),
);

final class SessionHandle implements Finalizable {
  SessionHandle(String route, String config)
    : _session = _call((arena, error) {
        final session = _sessionNew(
          route.toNativeUtf8(allocator: arena),
          config.toNativeUtf8(allocator: arena),
          error,
        );
        return session == nullptr ? null : session;
      }) {
    _finalizer.attach(this, _session, detach: this);
  }

  static final _finalizer = NativeFinalizer(Native.addressOf(_sessionFree));

  final Pointer<Void> _session;

  String start(String location) => _call(
    (arena, error) => _takeString(
      _sessionStart(_session, location.toNativeUtf8(allocator: arena), error),
    ),
  );

  String update(String location) => _call(
    (arena, error) => _takeString(
      _sessionUpdate(_session, location.toNativeUtf8(allocator: arena), error),
    ),
  );

  String advance() =>
      _call((_, error) => _takeString(_sessionAdvance(_session, error)));

  void dispose() {
    _finalizer.detach(this);
    _sessionFree(_session);
  }
}

/// Runs [body], which returns null if the library reported an error.
T _call<T extends Object>(T? Function(Arena arena, _Error error) body) =>
    using((arena) {
      final error = arena<Pointer<Utf8>>()..value = nullptr;
      final result = body(arena, error);
      if (result != null) return result;
      throw FerrostarException(_takeString(error.value) ?? 'Unknown error');
    });

/// Copies and frees a string of the library.
String? _takeString(Pointer<Utf8> string) {
  if (string == nullptr) return null;
  try {
    return string.toDartString();
  } finally {
    _stringFree(string);
  }
}
