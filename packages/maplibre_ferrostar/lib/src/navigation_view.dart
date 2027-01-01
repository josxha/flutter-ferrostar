import 'package:flutter/widgets.dart';
import 'package:flutter_ferrostar/flutter_ferrostar.dart' hide UserLocation;
import 'package:maplibre/maplibre.dart';
import 'package:maplibre_ferrostar/src/navigation_layer.dart';

/// The whole screen of a navigation: a map with the route and the user, below
/// a [NavigationOverlay].
///
/// To change more of the map than its [mapStyle], use a [NavigationLayer] in
/// your own [MapLibreMap].
class const NavigationView({
  /// The trip to show. Start it with [NavigationController.start].
  required final NavigationController controller,

  /// The style of the map.
  required final MapStyle mapStyle,

  super.key,

  /// Called when the user ends the navigation. Without it, there is no button
  /// for that.
  final VoidCallback? onEnd,

  /// The colors and text styles.
  final NavigationStyle style = const NavigationStyle(),

  /// The texts.
  final NavigationLabels labels = const NavigationLabels(),

  /// The zoom while following.
  final double zoom = 17,

  /// The pitch in degrees while following.
  final double pitch = 50,

  /// Further widgets and layers of the map, above the route.
  final List<Widget> mapChildren = const [],
}) extends StatefulWidget {
  @override
  State<NavigationView> createState() => _NavigationViewState();
}

class _NavigationViewState extends State<NavigationView> {
  NavigationCamera _camera = .following;

  void _setCamera(NavigationCamera camera) => setState(() => _camera = camera);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final covered = NavigationOverlay.coveredBy(
        constraints.biggest,
        safeArea: MediaQuery.paddingOf(context),
      );
      return Stack(
        children: [
          MapLibreMap(
            options: MapOptions(
              style: widget.mapStyle,
              padding: covered,
              initCamera: switch (widget.controller.route?.geometry.first) {
                null => null,
                final start => .position(
                  center: Geographic(lon: start.lng, lat: start.lat),
                  zoom: 15,
                ),
              },
            ),
            children: [
              NavigationLayer(
                controller: widget.controller,
                camera: _camera,
                onCameraChanged: _setCamera,
                style: widget.style,
                zoom: widget.zoom,
                pitch: widget.pitch,
              ),
              ...widget.mapChildren,
              // The attribution adds the safe area itself.
              SourceAttribution(
                padding: .only(
                  right: 10,
                  bottom:
                      covered.bottom -
                      MediaQuery.paddingOf(context).bottom +
                      10,
                ),
              ),
            ],
          ),
          Positioned.fill(
            child: NavigationOverlay(
              controller: widget.controller,
              isFollowing: _camera == .following,
              onFollowingChanged: (isFollowing) =>
                  _setCamera(isFollowing ? .following : .overview),
              onEnd: widget.onEnd,
              style: widget.style,
              labels: widget.labels,
            ),
          ),
        ],
      );
    },
  );
}
