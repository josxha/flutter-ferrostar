import 'dart:convert';

import 'package:ferrostar/src/bindings.dart' as bindings;
import 'package:ferrostar/src/config.dart';
import 'package:ferrostar/src/exception.dart';
import 'package:ferrostar/src/initialize.dart';
import 'package:ferrostar/src/location.dart';
import 'package:ferrostar/src/route.dart';
import 'package:ferrostar/src/trip_state.dart';

/// The navigation along one route.
///
/// Call [start] with the first location and [update] with every further one.
/// Create a new session for a new route, for example after the user left this
/// one. Call [dispose] when you are done.
///
/// Await [Ferrostar.ensureInitialized] before you create a session. Methods
/// throw a [FerrostarException] if the engine rejects a value.
final class NavigationSession {
  /// Creates a session for [route].
  new({required this.route, NavigationConfig? config})
    : _handle = bindings.SessionHandle(
        jsonEncode(route.toJson()),
        jsonEncode((config ?? NavigationConfig()).toJson()),
      );

  /// The route that the user follows.
  final NavigationRoute route;

  final bindings.SessionHandle _handle;
  TripState? _state;
  bool _isDisposed = false;

  /// The state after the last call, or null before [start].
  TripState? get state => _state;

  /// Starts the trip at [location]. Calling it again starts over.
  TripState start(UserLocation location) =>
      _read(() => _handle.start(jsonEncode(location.toJson())));

  /// Moves the user to [location].
  TripState update(UserLocation location) {
    _checkStarted();
    return _read(() => _handle.update(jsonEncode(location.toJson())));
  }

  /// Goes on to the next step, whatever [NavigationConfig.stepAdvance] says.
  /// On the last step, this ends the trip.
  TripState advanceToNextStep() {
    _checkStarted();
    return _read(_handle.advance);
  }

  /// Frees the memory of the engine. The session can't be used afterwards.
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _handle.dispose();
  }

  void _checkStarted() {
    if (_state == null) throw StateError('Call start() first.');
  }

  TripState _read(String Function() call) {
    if (_isDisposed) throw StateError('The session is disposed.');
    return _state = readTripState(call(), route);
  }
}
