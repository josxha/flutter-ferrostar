import 'dart:async';

import 'package:ferrostar/ferrostar.dart';
import 'package:flutter/foundation.dart';

/// Requests a route from the location [from] over the [waypoints] that are
/// left, or returns null if there is none.
typedef RouteRequest = Future<NavigationRoute?> Function(
  UserLocation from,
  List<Waypoint> waypoints,
);

/// Decides in which [state] to request a new route.
typedef RerouteCondition = bool Function(TripNavigating state);

/// Navigates along a route with the locations of the user.
///
/// It notifies its listeners whenever the trip changes, and requests a new
/// route when the user leaves the current one.
class NavigationController extends ChangeNotifier {
  /// Creates a controller. Call [start] to navigate.
  new({
    this.config,
    this.requestRoute,
    this.shouldReroute = isOffRoute,
    this.onSpokenInstruction,
    this.onError,
    this.rerouteInterval = const Duration(seconds: 10),
    this.rerouteDistance = 50,
  });

  /// The default of [shouldReroute]: whether the user is away from the whole
  /// route.
  static bool isOffRoute(TripNavigating state) => state.deviation is OffRoute;

  /// When a step is done and when the user is off the route, by default
  /// suited for driving.
  final NavigationConfig? config;

  /// Requests a new route while the user is off the current one. Without it,
  /// the controller keeps the route. To offer a choice of routes, let the user
  /// choose one in here.
  final RouteRequest? requestRoute;

  /// Whether to call [requestRoute] now, by default [isOffRoute]. It is only
  /// asked while the user is not on the current step of the route.
  final RerouteCondition shouldReroute;

  /// Called once for each instruction to speak, unless [isMuted].
  final ValueChanged<SpokenInstruction>? onSpokenInstruction;

  /// Called with errors of the locations and of [requestRoute]. The
  /// navigation goes on. By default, Flutter reports them.
  final void Function(Object error, StackTrace stackTrace)? onError;

  /// How long to wait between two calls of [requestRoute].
  final Duration rerouteInterval;

  /// How many meters the user has to move between two calls of
  /// [requestRoute], as the answer would be the same. After an error, the next
  /// call only waits for the [rerouteInterval].
  final double rerouteDistance;

  NavigationSession? _session;
  StreamSubscription<UserLocation>? _subscription;
  TripState? _state;
  NavigationRoute? _route;
  bool _isMuted = false;
  bool _isRerouting = false;
  bool _isDisposed = false;
  String? _spokenId;

  /// The time since the last call of [requestRoute].
  Stopwatch? _sinceReroute;

  /// Where the last call of [requestRoute] started, unless it failed.
  GeographicCoordinate? _reroutedAt;

  /// Counts the calls of [start], [stop] and [replaceRoute], so that what an
  /// earlier route still waits for doesn't change the current one.
  int _trip = 0;

  /// The state of the trip, or null before the first location and after
  /// [stop]. It stays on [TripComplete] after the arrival.
  TripState? get state => _state;

  /// The route, or null while there is no trip.
  NavigationRoute? get route => _route;

  /// Whether a new route is on its way, because the user left the current one.
  bool get isRerouting => _isRerouting;

  /// The location to show: on the route while the user follows it, otherwise
  /// where the device is.
  UserLocation? get location => switch (_state) {
    TripNavigating(deviation: NoDeviation(), :final snappedUserLocation) =>
      snappedUserLocation,
    final state => state?.userLocation,
  };

  /// Whether [onSpokenInstruction] is not called.
  bool get isMuted => _isMuted;

  set isMuted(bool value) {
    if (value == _isMuted) return;
    _isMuted = value;
    notifyListeners();
  }

  /// Navigates along [route] with the [locations] of the user, until the user
  /// arrives or [stop] is called. It ends the current trip, if there is one.
  ///
  /// Listening to [locations] starts once the engine is loaded. Throws a
  /// [FerrostarException] if the engine rejects the [route] or the [config].
  Future<void> start({
    required NavigationRoute route,
    required Stream<UserLocation> locations,
  }) async {
    stop();
    final trip = _trip;
    await Ferrostar.ensureInitialized();
    if (_isDisposed || trip != _trip) return;
    _session = NavigationSession(route: route, config: config);
    _route = route;
    _subscription = locations.listen(_onLocation, onError: _reportError);
    notifyListeners();
  }

  /// Goes on with [route] from the current location, for example after the user
  /// added a stop. It also replaces a route that is on its way.
  ///
  /// Throws a [StateError] if there is no trip, and a [FerrostarException] if
  /// the engine rejects the [route].
  void replaceRoute(NavigationRoute route) {
    if (_session == null) throw StateError('There is no trip.');
    _setRoute(route);
    _trip++;
    _isRerouting = false;
    notifyListeners();
  }

  /// Goes on to the next step, whatever [NavigationConfig.stepAdvance] says.
  /// On the last step, this ends the trip.
  ///
  /// It does nothing before the first location and after the arrival.
  void advanceToNextStep() {
    final session = _session;
    if (session == null || session.state == null) return;
    _onState(session.advanceToNextStep());
  }

  /// Ends the trip and forgets its [state] and [route].
  void stop() {
    _trip++;
    _endSession();
    _sinceReroute = null;
    _reroutedAt = null;
    _spokenId = null;
    if (_route == null) return;
    _route = null;
    _state = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _trip++;
    _endSession();
    super.dispose();
  }

  void _endSession() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    _session?.dispose();
    _session = null;
    _isRerouting = false;
  }

  void _onLocation(UserLocation location) {
    final session = _session;
    if (session == null) return;
    _onState(
      session.state == null
          ? session.start(location)
          : session.update(location),
    );
  }

  void _onState(TripState state) {
    _state = state;
    switch (state) {
      case TripNavigating():
        if (state.deviation is! NoDeviation) unawaited(_reroute(state));
        _speak(state.spokenInstruction);
      case TripComplete():
        _endSession();
    }
    notifyListeners();
  }

  void _speak(SpokenInstruction? instruction) {
    if (instruction == null || instruction.utteranceId == _spokenId) return;
    _spokenId = instruction.utteranceId;
    if (!_isMuted) onSpokenInstruction?.call(instruction);
  }

  /// Replaces the session by one for [route], at the same location.
  void _setRoute(NavigationRoute route) {
    final session = NavigationSession(route: route, config: config);
    _session?.dispose();
    _session = session;
    _route = route;
    if (_state case final state?) _state = session.start(state.userLocation);
  }

  Future<void> _reroute(TripNavigating state) async {
    final requestRoute = this.requestRoute;
    if (requestRoute == null || _isRerouting) return;
    if (_sinceReroute case final last? when last.elapsed < rerouteInterval) {
      return;
    }
    final location = state.userLocation.coordinate;
    if (_reroutedAt case final last?
        when last.distanceTo(location) < rerouteDistance) {
      return;
    }
    if (!shouldReroute(state)) return;
    _sinceReroute = Stopwatch()..start();
    _reroutedAt = location;
    _isRerouting = true;
    final trip = _trip;
    bool isCurrent() => !_isDisposed && trip == _trip && _session != null;
    try {
      final route = await requestRoute(
        state.userLocation,
        state.remainingWaypoints,
      );
      if (!isCurrent() || route == null) return;
      _setRoute(route);
    } on Object catch (error, stackTrace) {
      if (!isCurrent()) return;
      _reroutedAt = null;
      _reportError(error, stackTrace);
    } finally {
      if (isCurrent()) {
        _isRerouting = false;
        notifyListeners();
      }
    }
  }

  void _reportError(Object error, StackTrace stackTrace) {
    if (onError case final onError?) return onError(error, stackTrace);
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'flutter_ferrostar',
        context: ErrorDescription('while navigating'),
      ),
    );
  }
}
