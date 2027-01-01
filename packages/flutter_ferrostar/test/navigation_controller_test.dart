import 'dart:async';

import 'package:flutter_ferrostar/flutter_ferrostar.dart';
import 'package:flutter_test/flutter_test.dart';

import 'routes.dart';

void main() {
  late StreamController<UserLocation> locations;

  setUp(() => locations = StreamController());
  tearDown(() => unawaited(locations.close()));

  Future<void> send(double lat, double lng) async {
    locations.add(locationAt(lat, lng));
    await pumpEventQueue();
  }

  test('navigates to the destination', () async {
    final spoken = <String>[];
    var changes = 0;
    final controller = NavigationController(
      onSpokenInstruction: (instruction) => spoken.add(instruction.text),
    )..addListener(() => changes++);
    addTearDown(controller.dispose);

    final route = createRoute();
    await controller.start(route: route, locations: locations.stream);
    expect(controller.route, route);
    expect(controller.state, isNull);
    expect(controller.location, isNull);

    await send(0, 0);
    await send(0.001, 0.0001);
    expect(controller.state, isA<TripNavigating>());
    expect(controller.location!.coordinate.lng, closeTo(0, 1e-9));
    expect(spoken, ['Go north on North Road.']);
    expect(changes, 3);

    for (var lat = 0.002; lat <= 0.009; lat += 0.0002) {
      await send(lat, 0);
    }
    for (var lng = 0.0; lng <= 0.0091; lng += 0.0002) {
      await send(0.009, lng);
    }
    expect(controller.state, isA<TripComplete>());
    expect(locations.hasListener, isFalse);
    expect(controller.route, route);

    controller.stop();
    expect(controller.state, isNull);
    expect(controller.route, isNull);
  });

  test('speaks nothing while muted', () async {
    final spoken = <String>[];
    final controller = NavigationController(
      onSpokenInstruction: (instruction) => spoken.add(instruction.text),
    )..isMuted = true;
    addTearDown(controller.dispose);
    await controller.start(route: createRoute(), locations: locations.stream);
    await send(0, 0);
    controller.isMuted = false;
    await send(0.001, 0);
    expect(spoken, isEmpty);
  });

  test('requests a new route when the user leaves the current one', () async {
    final answer = Completer<NavigationRoute?>();
    final requests = <(UserLocation, List<Waypoint>)>[];
    final spoken = <String>[];
    final controller = NavigationController(
      requestRoute: (from, waypoints) {
        requests.add((from, waypoints));
        return answer.future;
      },
      onSpokenInstruction: (instruction) => spoken.add(instruction.utteranceId),
    );
    addTearDown(controller.dispose);
    final route = createRoute();
    await controller.start(route: route, locations: locations.stream);
    await send(0, 0);
    for (var i = 0; i < 4; i++) {
      await send(0, 1);
    }
    expect(controller.isRerouting, isTrue);
    expect(controller.location!.coordinate.lng, 1);
    final (from, waypoints) = requests.single;
    expect(from.coordinate.lng, 1);
    expect(waypoints.single.coordinate, route.geometry.last);

    final newRoute = createRoute(lng: 1);
    answer.complete(newRoute);
    await pumpEventQueue();
    expect(controller.isRerouting, isFalse);
    expect(controller.route, newRoute);
    await send(0.001, 1);
    final state = controller.state! as TripNavigating;
    expect(state.deviation, isA<NoDeviation>());
    expect(spoken, hasLength(2));
  });

  test('goes on when a request fails, and waits before the next', () async {
    final errors = <Object>[];
    var requests = 0;
    final controller = NavigationController(
      requestRoute: (_, _) async {
        requests++;
        throw StateError('offline');
      },
      onError: (error, _) => errors.add(error),
    );
    addTearDown(controller.dispose);
    await controller.start(route: createRoute(), locations: locations.stream);
    await send(0, 0);
    for (var i = 0; i < 4; i++) {
      await send(0, 1);
    }
    expect(requests, 1);
    expect(errors.single, isStateError);
    expect(controller.isRerouting, isFalse);
    expect(controller.state, isA<TripNavigating>());
  });

  test('asks the app whether to request a new route', () async {
    final deviations = <RouteDeviation>[];
    var requests = 0;
    final controller = NavigationController(
      requestRoute: (_, _) async {
        requests++;
        return null;
      },
      shouldReroute: (state) {
        deviations.add(state.deviation);
        return deviations.length > 1;
      },
    );
    addTearDown(controller.dispose);
    await controller.start(route: createRoute(), locations: locations.stream);
    await send(0, 0);
    expect(deviations, isEmpty);
    // On the second step.
    for (var i = 0; i < 2; i++) {
      await send(0.009, 0.005);
    }
    expect(deviations.single, isA<OffStepOnRoute>());
    expect(requests, 0);
    await send(0.009, 0.005);
    expect(requests, 1);
  });

  test('requests no second route from the same place', () async {
    var requests = 0;
    final controller = NavigationController(
      rerouteInterval: .zero,
      requestRoute: (_, _) async {
        requests++;
        return null;
      },
    );
    addTearDown(controller.dispose);
    await controller.start(route: createRoute(), locations: locations.stream);
    await send(0, 0);
    for (var i = 0; i < 4; i++) {
      await send(0, 1);
    }
    expect(requests, 1);
    await send(0, 1.0004);
    expect(requests, 1);
    await send(0, 1.0005);
    expect(requests, 2);
  });

  test('replaces the route and ignores the one on its way', () async {
    final answer = Completer<NavigationRoute?>();
    final controller = NavigationController(
      requestRoute: (_, _) => answer.future,
    );
    addTearDown(controller.dispose);
    expect(() => controller.replaceRoute(createRoute()), throwsStateError);
    await controller.start(route: createRoute(), locations: locations.stream);
    await send(0, 0);
    await send(0, 1);
    await send(0, 1);
    expect(controller.isRerouting, isTrue);

    final route = createRoute(lng: 1);
    controller.replaceRoute(route);
    expect(controller.isRerouting, isFalse);
    expect(controller.route, route);
    answer.complete(createRoute(lng: 2));
    await pumpEventQueue();
    expect(controller.route, route);
    await send(0.001, 1);
    final state = controller.state! as TripNavigating;
    expect(state.deviation, isA<NoDeviation>());
  });

  test('goes on to the next step by hand', () async {
    final controller = NavigationController();
    addTearDown(controller.dispose);
    await controller.start(route: createRoute(), locations: locations.stream);
    controller.advanceToNextStep();
    expect(controller.state, isNull);
    await send(0, 0);
    controller.advanceToNextStep();
    final state = controller.state! as TripNavigating;
    expect(state.currentStep!.roadName, 'East Road');
    controller
      ..advanceToNextStep()
      ..advanceToNextStep();
    expect(controller.state, isA<TripComplete>());
    controller.advanceToNextStep();
    expect(locations.hasListener, isFalse);
  });

  test('ignores an answer after the trip ended', () async {
    final answer = Completer<NavigationRoute?>();
    final controller = NavigationController(
      requestRoute: (_, _) => answer.future,
    );
    await controller.start(route: createRoute(), locations: locations.stream);
    await send(0, 0);
    await send(0, 1);
    await send(0, 1);
    expect(controller.isRerouting, isTrue);
    controller.stop();
    expect(controller.isRerouting, isFalse);
    controller.dispose();
    answer.complete(createRoute(lng: 1));
    await pumpEventQueue();
    expect(controller.route, isNull);
  });

  test('reports errors of the locations', () async {
    final errors = <Object>[];
    final controller = NavigationController(
      onError: (error, _) => errors.add(error),
    );
    addTearDown(controller.dispose);
    await controller.start(route: createRoute(), locations: locations.stream);
    locations.addError('no signal');
    await pumpEventQueue();
    await send(0, 0);
    expect(errors, ['no signal']);
    expect(controller.state, isA<TripNavigating>());
  });
}
