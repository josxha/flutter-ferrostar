import 'package:ferrostar_example/routing.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:maplibre/maplibre.dart' hide UserLocation;
import 'package:maplibre_ferrostar/maplibre_ferrostar.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('follows the drive on the map until the arrival', (tester) async {
    await Ferrostar.ensureInitialized();
    final route = await loadExampleRoute();
    final controller = NavigationController();
    addTearDown(controller.dispose);
    await controller.start(
      route: route,
      locations: simulateDrive(
        route,
        interval: const Duration(milliseconds: 50),
        speedFactor: 40,
      ),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: NavigationView(
          controller: controller,
          // Without tiles, so that the test needs no network.
          mapStyle: const .json('{"version":8,"sources":{},"layers":[]}'),
        ),
      ),
    );

    MapController map() =>
        MapController.of(tester.element(find.byType(NavigationLayer)));
    Future<void> pumpUntil(String reason, bool Function() condition) async {
      final timeout = Stopwatch()..start();
      while (!condition()) {
        if (timeout.elapsed > const Duration(seconds: 60)) {
          fail(
            'Timeout: $reason. ${controller.location?.coordinate}, '
            '${map().getCamera()}',
          );
        }
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    // The camera is within 200 m of the user, who drives 240 m per second.
    bool isNearUser() {
      final user = controller.location?.coordinate;
      if (user == null || find.byType(NavigationLayer).evaluate().isEmpty) {
        return false;
      }
      final camera = map().getCamera();
      return camera.zoom > 16.5 &&
          camera.pitch > 40 &&
          (camera.center.lat - user.lat).abs() < 0.002 &&
          (camera.center.lon - user.lng).abs() < 0.003;
    }

    await pumpUntil('the camera follows', isNearUser);
    await tester.tap(find.bySemanticsLabel('Zoom in'));
    await pumpUntil(
      'the camera follows closer',
      () => isNearUser() && map().getCamera().zoom > 17.9,
    );
    await tester.tap(find.bySemanticsLabel('Show the whole route'));
    await pumpUntil('the whole route', () => map().getCamera().zoom < 15);
    await pumpUntil('the camera is flat', () => map().getCamera().pitch < 1);
    await tester.tap(find.bySemanticsLabel('Follow my location'));
    await pumpUntil('the camera follows again', isNearUser);
    await pumpUntil('the arrival', () => controller.state is TripComplete);
    await tester.pump();
    expect(find.text('You have arrived'), findsOne);
    await tester.pumpWidget(const SizedBox());
  });
}
