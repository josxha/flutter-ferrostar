import 'package:ferrostar/src/navigation_session.dart';
import 'package:ferrostar/src/trip_state.dart';

/// Decides when a [NavigationSession] goes on to the next step or waypoint,
/// and when the user is off the route.
///
/// The defaults suit driving. Distances are in whole meters from 0 to 65535,
/// unless they are a `double`.
final class NavigationConfig {
  /// Creates a configuration.
  new({
    WaypointAdvance? waypointAdvance,
    StepAdvance? stepAdvance,
    StepAdvance? arrivalStepAdvance,
    RouteDeviationTracking? deviationTracking,
    this.snapCourseToRoute = true,
  }) : waypointAdvance = waypointAdvance ?? .withinRange(100),
       stepAdvance = stepAdvance ?? .distanceEntryAndExit(),
       arrivalStepAdvance = arrivalStepAdvance ?? .distanceToEndOfStep(),
       deviationTracking = deviationTracking ?? .staticThreshold();

  /// When a waypoint counts as visited.
  final WaypointAdvance waypointAdvance;

  /// When a step is done.
  final StepAdvance stepAdvance;

  /// When one of the last two steps is done. Nobody drives on after the
  /// destination, so a condition that waits for that never ends the trip.
  final StepAdvance arrivalStepAdvance;

  /// When the user is off the route.
  final RouteDeviationTracking deviationTracking;

  /// Whether the course of [TripNavigating.snappedUserLocation] follows the
  /// route instead of the course that the device reports.
  final bool snapCourseToRoute;

  /// The JSON of the engine.
  Map<String, Object?> toJson() => {
    'waypointAdvance': waypointAdvance._json,
    'stepAdvanceCondition': stepAdvance._json,
    'arrivalStepAdvanceCondition': arrivalStepAdvance._json,
    'routeDeviationTracking': deviationTracking._json,
    'snappedLocationCourseFiltering': snapCourseToRoute ? 'SnapToRoute' : 'Raw',
  };
}

/// When a waypoint counts as visited. The destination never does: the trip
/// ends with the last step.
final class WaypointAdvance {
  /// Once the user is within [meters] of it.
  new withinRange(double meters) : _json = {'WaypointWithinRange': meters};

  /// Once a step that passes within [meters] of it is done. This also works
  /// if the user skips a part of the route.
  new alongAdvancingStep(double meters)
    : _json = {'WaypointAlongAdvancingStep': meters};

  final Object _json;
}

/// When a [StepAdvance.distanceFromStep] may end the step.
enum DeviationPolicy {
  /// Always.
  always('Always'),

  /// Only while the user is somewhere on the route.
  whileOnRoute('WhileOnRoute'),

  /// Only while the user is on the current step.
  whileOnCurrentStep('WhileOnCurrentStep');

  const new(this._json);

  final String _json;
}

/// When a step is done.
///
/// Every condition but [StepAdvance.manual] ignores locations that are less
/// accurate than its `minimumHorizontalAccuracy` in meters.
final class StepAdvance {
  /// Only when the app calls [NavigationSession.advanceToNextStep].
  new manual() : _json = 'Manual';

  /// Once the user is within [distance] of the end of the step.
  new distanceToEndOfStep({
    int distance = 30,
    int minimumHorizontalAccuracy = 32,
  }) : _json = {
         'DistanceToEndOfStep': {
           'distance': distance,
           'minimumHorizontalAccuracy': minimumHorizontalAccuracy,
         },
       };

  /// Once the user is at least [distance] away from the line of the step.
  ///
  /// This is late, but works on routes that cross themselves. It can end very
  /// short steps and U-turns too early.
  new distanceFromStep({
    required int distance,
    int minimumHorizontalAccuracy = 32,
    DeviationPolicy policy = .whileOnRoute,
  }) : _json = {
         'DistanceFromStep': {
           'distance': distance,
           'minimumHorizontalAccuracy': minimumHorizontalAccuracy,
           'calculationPolicy': policy._json,
         },
       };

  /// Once the user was within [distanceToEndOfStep] of the end of the step,
  /// and is then [distanceAfterEndOfStep] past it.
  new distanceEntryAndExit({
    int distanceToEndOfStep = 30,
    int distanceAfterEndOfStep = 5,
    int minimumHorizontalAccuracy = 32,
  }) : _json = {
         'DistanceEntryExit': {
           'distanceToEndOfStep': distanceToEndOfStep,
           'distanceAfterEndStep': distanceAfterEndOfStep,
           'minimumHorizontalAccuracy': minimumHorizontalAccuracy,
           'hasReachedEndOfCurrentStep': false,
         },
       };

  /// Like [StepAdvance.distanceEntryAndExit], but measures the way past the
  /// end along the route. This suits walking, where people cross the street or
  /// wander around.
  new distanceEntryAndSnappedExit({
    int distanceToEndOfStep = 30,
    int distanceAfterEndOfStep = 5,
    int minimumHorizontalAccuracy = 32,
  }) : _json = {
         'DistanceEntryAndSnappedExit': {
           'distanceToEndOfStep': distanceToEndOfStep,
           'distanceAfterEndStep': distanceAfterEndOfStep,
           'minimumHorizontalAccuracy': minimumHorizontalAccuracy,
           'hasReachedEndOfCurrentStep': false,
         },
       };

  /// Once one of the [conditions] is met.
  new any(List<StepAdvance> conditions)
    : _json = {
        'OrAdvanceConditions': {
          'conditions': [for (final condition in conditions) condition._json],
        },
      };

  /// Once all [conditions] are met.
  new all(List<StepAdvance> conditions)
    : _json = {
        'AndAdvanceConditions': {
          'conditions': [for (final condition in conditions) condition._json],
        },
      };

  final Object _json;
}

/// When the user is off the route.
final class RouteDeviationTracking {
  /// Never.
  new none() : _json = 'None';

  /// Once the user is more than [maxAcceptableDeviation] meters away. Locations
  /// that are less accurate than [minimumHorizontalAccuracy] are ignored.
  new staticThreshold({
    int minimumHorizontalAccuracy = 15,
    double maxAcceptableDeviation = 50,
  }) : _json = {
         'StaticThreshold': {
           'minimumHorizontalAccuracy': minimumHorizontalAccuracy,
           'maxAcceptableDeviation': maxAcceptableDeviation,
         },
       };

  final Object _json;
}
