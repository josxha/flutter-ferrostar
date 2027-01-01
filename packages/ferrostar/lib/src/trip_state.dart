import 'dart:convert';

import 'package:ferrostar/src/annotation.dart';
import 'package:ferrostar/src/json.dart';
import 'package:ferrostar/src/location.dart';
import 'package:ferrostar/src/navigation_session.dart';
import 'package:ferrostar/src/route.dart';

/// Where the user is on the trip. A [NavigationSession] returns a new one for
/// every location.
sealed class const TripState({
  /// The location as the device reported it.
  required final UserLocation userLocation,

  /// The distance and time since the start.
  required final TripSummary summary,
});

/// The user is on the way.
final class const TripNavigating({
  required super.userLocation,
  required super.summary,

  /// The location moved to the closest point of the route. Show this one
  /// while the user is on the route.
  required final UserLocation snappedUserLocation,

  /// The steps that are left. The first one is the current step.
  required final List<RouteStep> remainingSteps,

  /// The waypoints that are left. The first one is the next to visit. Use
  /// them to request a new route.
  required final List<Waypoint> remainingWaypoints,

  /// What is left of the trip.
  required final TripProgress progress,

  /// Whether the user left the route.
  required final RouteDeviation deviation,

  /// The index of the point of the current step's geometry where the segment
  /// that the user is on starts.
  final int? currentStepGeometryIndex,

  /// What to show now.
  final VisualInstruction? visualInstruction,

  /// What to say now. It stays the same over many locations, so compare its
  /// [SpokenInstruction.utteranceId] before you speak it.
  final SpokenInstruction? spokenInstruction,

  /// The entry of [RouteStep.annotations] for the current segment, as encoded
  /// JSON.
  final String? annotationJson,
}) extends TripState {
  /// The step that the user is on.
  RouteStep? get currentStep => remainingSteps.firstOrNull;

  /// The decoded [annotationJson], such as the speed limit.
  SegmentAnnotation? get annotation => switch (annotationJson) {
    null => null,
    final json => SegmentAnnotation(jsonDecode(json) as Json),
  };
}

/// The user arrived.
final class const TripComplete({
  required super.userLocation,
  required super.summary,
}) extends TripState;

/// What is left of the trip.
final class const TripProgress({
  /// The distance to the next maneuver in meters.
  required final double distanceToNextManeuver,

  /// The time to the next maneuver in seconds.
  required final double durationToNextManeuver,

  /// The distance to the destination in meters.
  required final double distanceRemaining,

  /// The time to the destination in seconds.
  required final double durationRemaining,
});

/// What the user did so far.
final class const TripSummary({
  /// The distance between the reported locations in meters.
  required final double distanceTraveled,

  /// The distance along the route in meters.
  required final double snappedDistanceTraveled,

  /// When the trip started.
  required final DateTime startedAt,

  /// When the user arrived.
  final DateTime? endedAt,
});

/// Whether the user is on the route.
///
/// The engine compares each location with the route when the next one arrives,
/// so a deviation shows up one location late.
sealed class const RouteDeviation();

/// The user is on the current step, or the location is too inaccurate to tell.
final class const NoDeviation() extends RouteDeviation;

/// The user is on a later step of the route, for example after a shortcut.
final class const OffStepOnRoute(
  /// The distance to the current step in meters.
  final double distance,
) extends RouteDeviation;

/// The user is away from the whole route. This is the time to request a new
/// one.
final class const OffRoute(
  /// The distance to the current step in meters.
  final double distance,
) extends RouteDeviation;

/// Reads the answer of the library to a change of the session.
TripState readTripState(String json, NavigationRoute route) {
  final update = jsonDecode(json) as Json;
  final trip = update.object('trip');
  if (trip.objectOrNull('Complete') case final complete?) {
    return TripComplete(
      userLocation: .fromJson(complete.object('user_location')),
      summary: _readSummary(complete.object('summary')),
    );
  }
  final state = trip.object('Navigating');
  final progress = state.object('progress');
  return TripNavigating(
    userLocation: .fromJson(state.object('userLocation')),
    summary: _readSummary(state.object('summary')),
    snappedUserLocation: .fromJson(state.object('snappedUserLocation')),
    currentStepGeometryIndex: state.integerOrNull('currentStepGeometryIndex'),
    remainingSteps: route.steps.sublist(
      route.steps.length - update.integer('remainingStepCount'),
    ),
    remainingWaypoints: state.objects('remainingWaypoints', Waypoint.fromJson),
    progress: TripProgress(
      distanceToNextManeuver: progress.number('distanceToNextManeuver'),
      durationToNextManeuver: progress.number('durationToNextManeuver'),
      distanceRemaining: progress.number('distanceRemaining'),
      durationRemaining: progress.number('durationRemaining'),
    ),
    deviation: _readDeviation(state['deviation']),
    visualInstruction: switch (state.objectOrNull('visualInstruction')) {
      null => null,
      final instruction => .fromJson(instruction),
    },
    spokenInstruction: switch (state.objectOrNull('spokenInstruction')) {
      null => null,
      final instruction => .fromJson(instruction),
    },
    annotationJson: state.stringOrNull('annotationJson'),
  );
}

TripSummary _readSummary(Json json) => TripSummary(
  distanceTraveled: json.number('distanceTraveled'),
  snappedDistanceTraveled: json.number('snappedDistanceTraveled'),
  startedAt: json.timeOrNull('startedAt')!,
  endedAt: json.timeOrNull('endedAt'),
);

RouteDeviation _readDeviation(Object? json) => switch (json) {
  'NoDeviation' => const NoDeviation(),
  {'Deviation': {'kind': {'OffStepOnRoute': final Json kind}}} =>
    OffStepOnRoute(kind.number('deviationFromStepLine')),
  {'Deviation': {'kind': {'CompletelyOffRoute': final Json kind}}} => OffRoute(
    kind.number('deviationFromRouteLine'),
  ),
  _ => throw FormatException('Unknown deviation', json),
};
