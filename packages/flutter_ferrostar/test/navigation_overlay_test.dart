import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_ferrostar/flutter_ferrostar.dart';
import 'package:flutter_test/flutter_test.dart';

import 'routes.dart';

void main() {
  setUpAll(Ferrostar.ensureInitialized);

  for (final size in const [Size(360, 640), Size(640, 360), Size(1100, 500)]) {
    testWidgets('shows the trip on a screen of $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final locations = StreamController<UserLocation>();
      final controller = NavigationController(onSpokenInstruction: (_) {});
      addTearDown(() {
        controller.dispose();
        unawaited(locations.close());
      });
      final following = <bool>[];
      final zooms = <double>[];
      await tester.pumpWidget(
        Directionality(
          textDirection: .ltr,
          child: MediaQuery.fromView(
            view: tester.view,
            child: NavigationOverlay(
              controller: controller,
              onFollowingChanged: following.add,
              onZoom: zooms.add,
              onEnd: controller.stop,
            ),
          ),
        ),
      );
      expect(find.text('Waiting for your location'), findsOne);

      await tester.runAsync(() async {
        await controller.start(
          route: createRoute(),
          locations: locations.stream,
        );
        locations.add(locationAt(0, 0));
      });
      await tester.pump();
      await tester.pump();
      expect(find.text('East Road'), findsOne);
      expect(find.text('North Road'), findsOne);

      // The panels are in the area that the overlay says it covers.
      final free = NavigationOverlay.coveredBy(
        size,
      ).deflateRect(Offset.zero & size);
      expect(
        tester.getRect(find.byType(TripProgressBar)).overlaps(free),
        isFalse,
      );

      expect(find.bySemanticsLabel('Speed limit 50 km/h'), findsOne);
      await tester.tap(find.bySemanticsLabel('Zoom in'));
      await tester.tap(find.bySemanticsLabel('Zoom out'));
      expect(zooms, [1, -1]);

      await tester.tap(find.text('East Road'));
      await tester.pump();
      expect(find.text('Arrive'), findsOne);
      await tester.tap(find.text('East Road'));
      await tester.pump();
      expect(find.text('Arrive'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Mute the voice'));
      await tester.pump();
      expect(controller.isMuted, isTrue);
      expect(find.bySemanticsLabel('Unmute the voice'), findsOne);
      await tester.tap(find.bySemanticsLabel('Show the whole route'));
      expect(following, [false]);
      await tester.tap(find.bySemanticsLabel('End navigation'));
      expect(controller.route, isNull);
    });
  }

  testWidgets('fits on a small screen with many steps', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 500)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final route = createRoute();
    final locations = StreamController<UserLocation>();
    final controller = NavigationController(onSpokenInstruction: (_) {});
    addTearDown(() {
      controller.dispose();
      unawaited(locations.close());
    });
    await tester.runAsync(() async {
      await controller.start(
        route: NavigationRoute(
          geometry: route.geometry,
          bounds: route.bounds,
          distance: route.distance,
          waypoints: route.waypoints,
          steps: [
            route.steps.first,
            for (var i = 0; i < 50; i++) route.steps[1],
            route.steps.last,
          ],
        ),
        locations: locations.stream,
      );
      locations.add(locationAt(0, 0));
    });
    await tester.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: MediaQuery.fromView(
          view: tester.view,
          child: NavigationOverlay(
            controller: controller,
            onFollowingChanged: (_) {},
            onZoom: (_) {},
            onEnd: () {},
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Zoom in'), findsNothing);

    await tester.tap(find.text('East Road'));
    await tester.pump();
    expect(find.text('Turn right'), findsWidgets);
    expect(find.text('Arrive'), findsNothing);
    await tester.drag(find.byType(StepList), const Offset(0, -5000));
    await tester.pump();
    expect(find.text('Arrive'), findsOne);
  });
}
