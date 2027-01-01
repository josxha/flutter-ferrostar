import 'dart:convert';

import 'package:ferrostar/ferrostar.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  late NavigationRoute route;

  setUpAll(() async {
    await Ferrostar.ensureInitialized();
    route = NavigationRoute.parseOsrm(valhallaResponse).first;
  });

  group('NavigationRoute', () {
    test('reads an OSRM response', () {
      expect(route.steps, hasLength(greaterThan(2)));
      expect(route.waypoints, hasLength(2));
      expect(route.waypoints.last.kind, WaypointKind.stop);
      expect(
        route.distance,
        closeTo(route.steps.fold(0, (sum, step) => sum + step.distance), 1),
      );
      final first = route.steps.first;
      expect(first.visualInstructions, isNotEmpty);
      expect(first.spokenInstructions.first.text, isNotEmpty);
      final maneuvers = [
        for (final step in route.steps)
          for (final instruction in step.visualInstructions)
            instruction.primary.maneuverType,
      ];
      expect(maneuvers, contains(ManeuverType.arrive));
      expect(maneuvers, isNot(contains(null)));
    });

    test('reads the lanes', () {
      final route = NavigationRoute.parseOsrm(lanesResponse).first;
      final lanes = [
        for (final step in route.steps)
          for (final instruction in step.visualInstructions)
            ...?instruction.sub?.lanes,
      ];
      expect(lanes.where((lane) => lane.active), isNotEmpty);
      expect(lanes.first.directions, isNotEmpty);
    });

    test('survives its JSON', () {
      final json = jsonEncode(route.toJson());
      final copy = NavigationRoute.fromJson(
        jsonDecode(json) as Map<String, Object?>,
      );
      expect(jsonEncode(copy.toJson()), json);
    });

    test('reports an invalid response', () {
      for (final response in ['', '{}', '{"code":"NoRoute"}', 'ä\u0000"']) {
        expect(
          () => NavigationRoute.parseOsrm(response),
          throwsA(
            isA<FerrostarException>().having(
              (e) => e.message,
              'message',
              allOf(isNotEmpty, isNot(startsWith('Error'))),
            ),
          ),
          reason: response,
        );
      }
    });
  });

  test('SegmentAnnotation reads the speed limit', () {
    SpeedLimit? read(Object? json) =>
        SegmentAnnotation({'maxspeed': json}).speedLimit;

    expect(
      read({'speed': 50, 'unit': 'km/h'}),
      const MaximumSpeed(50, .kilometersPerHour),
    );
    final mph = read({'speed': 30, 'unit': 'mph'})! as MaximumSpeed;
    expect(mph.valueIn(.kilometersPerHour), closeTo(48.28, 0.01));
    expect(read({'none': true}), isA<NoSpeedLimit>());
    expect(read({'unknown': true}), isNull);
    expect(read(null), isNull);
  });

  group('NavigationSession', () {
    test('follows the route to the destination', () {
      final session = NavigationSession(route: route);
      addTearDown(session.dispose);
      expect(session.state, isNull);

      var state = session.start(_at(route.geometry.first));
      expect(state, same(session.state));
      var stepsLeft = route.steps.length;
      var distanceLeft = double.infinity;
      final banners = <String>{};
      final utterances = <String>{};
      for (final location in _drive(route)) {
        state = session.update(location);
        if (state is! TripNavigating) break;
        expect(state.deviation, isA<NoDeviation>());
        expect(state.remainingSteps.length, lessThanOrEqualTo(stepsLeft));
        expect(state.currentStep, same(state.remainingSteps.first));
        expect(state.progress.distanceRemaining, lessThan(distanceLeft + 1));
        stepsLeft = state.remainingSteps.length;
        distanceLeft = state.progress.distanceRemaining;
        banners.add('${state.visualInstruction?.primary.text}');
        utterances.add('${state.spokenInstruction?.utteranceId}');
      }

      expect(state, isA<TripComplete>());
      expect(state.summary.distanceTraveled, closeTo(route.distance, 60));
      expect(state.summary.endedAt, isNotNull);
      expect(banners.length, greaterThan(2));
      expect(utterances.length, greaterThan(2));
    });

    test('reports the annotation of the segment', () {
      final session = NavigationSession(route: route);
      addTearDown(session.dispose);
      session.start(_at(route.geometry.first));
      final annotations = [
        for (final location in _drive(route))
          if (session.update(location) case final TripNavigating state)
            ?state.annotation,
      ];
      expect(annotations, isNotEmpty);
      expect(annotations.first.distance, isPositive);
      expect(annotations.first.speed, isPositive);
    });

    test('detects that the user is off the route', () {
      final session = NavigationSession(route: route);
      addTearDown(session.dispose);
      session.start(_at(route.geometry.first));
      final away = _at(
        GeographicCoordinate(
          route.geometry.first.lat + 0.1,
          route.geometry.first.lng,
        ),
      );
      session.update(away);
      final state = session.update(away) as TripNavigating;
      expect(
        state.deviation,
        isA<OffRoute>().having((d) => d.distance, 'distance', greaterThan(50)),
      );
      expect(state.remainingWaypoints, hasLength(1));
    });

    test('goes on to the next step by hand', () {
      final session = NavigationSession(
        route: route,
        config: NavigationConfig(
          stepAdvance: .manual(),
          arrivalStepAdvance: .manual(),
          deviationTracking: .none(),
        ),
      );
      addTearDown(session.dispose);
      session.start(_at(route.geometry.first));
      for (var left = route.steps.length - 1; left > 0; left--) {
        final state = session.advanceToNextStep() as TripNavigating;
        expect(state.remainingSteps, hasLength(left));
      }
      expect(session.advanceToNextStep(), isA<TripComplete>());
    });

    test('accepts every condition', () {
      for (final condition in <StepAdvance>[
        .manual(),
        .distanceToEndOfStep(),
        for (final policy in DeviationPolicy.values)
          .distanceFromStep(distance: 20, policy: policy),
        .distanceEntryAndExit(),
        .distanceEntryAndSnappedExit(),
        .any([.manual(), .distanceToEndOfStep()]),
        .all([.distanceFromStep(distance: 1), .distanceEntryAndExit()]),
      ]) {
        NavigationSession(
          route: route,
          config: NavigationConfig(
            stepAdvance: condition,
            waypointAdvance: .alongAdvancingStep(10),
            snapCourseToRoute: false,
          ),
        ).dispose();
      }
    });

    test('keeps the location', () {
      final session = NavigationSession(
        route: route,
        config: NavigationConfig(snapCourseToRoute: false),
      );
      addTearDown(session.dispose);
      final location = UserLocation(
        coordinate: route.geometry.first,
        horizontalAccuracy: 4.5,
        timestamp: DateTime.utc(2026, 12, 24, 18, 30, 1, 234),
        course: 359.7,
        courseAccuracy: 2.2,
        speed: 13.9,
        speedAccuracy: 0.5,
      );
      final actual = session.start(location).userLocation;
      expect(actual.coordinate, location.coordinate);
      expect(actual.horizontalAccuracy, 4.5);
      expect(actual.timestamp, location.timestamp);
      expect(actual.course, 0);
      expect(actual.courseAccuracy, 2);
      expect(actual.speed, 13.9);
      expect(actual.speedAccuracy, 0.5);
    });

    test('rejects an invalid configuration', () {
      expect(
        () => NavigationSession(
          route: route,
          config: NavigationConfig(
            stepAdvance: .distanceToEndOfStep(distance: -1),
          ),
        ),
        throwsA(isA<FerrostarException>()),
      );
    });

    test('can only be used between start and dispose', () {
      final session = NavigationSession(route: route);
      final location = _at(route.geometry.first);
      expect(() => session.update(location), throwsStateError);
      expect(session.advanceToNextStep, throwsStateError);
      session
        ..start(location)
        ..dispose()
        ..dispose();
      expect(() => session.update(location), throwsStateError);
      expect(() => session.start(location), throwsStateError);
    });
  });
}

/// Locations along the whole route, a few on each segment.
Iterable<UserLocation> _drive(NavigationRoute route) sync* {
  for (var i = 0; i + 1 < route.geometry.length; i++) {
    final from = route.geometry[i];
    final to = route.geometry[i + 1];
    for (var k = 1; k <= 4; k++) {
      yield _at(
        GeographicCoordinate(
          from.lat + (to.lat - from.lat) * k / 4,
          from.lng + (to.lng - from.lng) * k / 4,
        ),
      );
    }
  }
}

UserLocation _at(GeographicCoordinate coordinate) => UserLocation(
  coordinate: coordinate,
  horizontalAccuracy: 5,
  timestamp: DateTime.utc(2026),
);
