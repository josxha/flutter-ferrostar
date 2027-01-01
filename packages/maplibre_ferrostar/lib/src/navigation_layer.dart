import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_ferrostar/flutter_ferrostar.dart';
import 'package:maplibre/maplibre.dart' as maplibre show UserLocation;
import 'package:maplibre/maplibre.dart' hide UserLocation;

/// What the camera of a [NavigationLayer] shows.
enum NavigationCamera {
  /// The user, with the direction of travel on top.
  following,

  /// The whole route.
  overview,

  /// What the user moved the map to.
  free,
}

/// Shows the route and the user of [controller] on a [MapLibreMap], and moves
/// its camera. Use it in [MapLibreMap.children].
class const NavigationLayer({
  /// The trip to show.
  required final NavigationController controller,

  super.key,

  /// What the camera shows.
  final NavigationCamera camera = .following,

  /// Called with [NavigationCamera.free] when the user moves the map. Without
  /// it, the camera doesn't follow again after that.
  final ValueChanged<NavigationCamera>? onCameraChanged,

  /// The colors of the route and the user.
  final NavigationStyle style = const NavigationStyle(),

  /// The zoom while following.
  final double zoom = 17,

  /// The pitch in degrees while following.
  final double pitch = 50,

  /// Where the user is in the visible area of the map while following.
  final Alignment alignment = const Alignment(0, 0.6),
}) extends StatefulWidget {
  @override
  State<NavigationLayer> createState() => _NavigationLayerState();
}

class _NavigationLayerState extends State<NavigationLayer> {
  /// The route that [_line] shows.
  NavigationRoute? _route;
  List<Feature<LineString>> _line = const [];
  List<Feature<Point>> _destination = const [];
  List<Feature<LineString>> _traveled = const [];

  /// The state before the last location.
  TripState? _previous;
  TripState? _current;

  /// Whether the camera arrived at the user and moves along.
  bool _isTracking = false;

  /// Counts the camera moves, so that only the latest one starts to track.
  int _moves = 0;
  Uint8List? _arrow;
  Color? _arrowColor;

  /// The locations of the trip, starting with the current one.
  late Stream<maplibre.UserLocation> _locations = _locationsOf(
    widget.controller,
  );

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTrip);
    _readTrip();
    unawaited(_loadArrow());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_moves == 0) _moveCamera();
  }

  @override
  void didUpdateWidget(NavigationLayer old) {
    super.didUpdateWidget(old);
    if (widget.controller != old.controller) {
      old.controller.removeListener(_onTrip);
      widget.controller.addListener(_onTrip);
      _locations = _locationsOf(widget.controller);
      _readTrip();
    }
    if (widget.style.routeColor != old.style.routeColor) {
      unawaited(_loadArrow());
    }
    if (widget.controller != old.controller ||
        widget.camera != old.camera ||
        widget.zoom != old.zoom ||
        widget.pitch != old.pitch) {
      _moveCamera();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTrip);
    super.dispose();
  }

  void _onTrip() {
    final hadLocation = _current != null;
    final route = _route;
    setState(_readTrip);
    final isNewRoute = route != _route;
    if ((!hadLocation && _current != null) ||
        (isNewRoute && widget.camera == .overview)) {
      _moveCamera();
    }
  }

  void _readTrip() {
    final controller = widget.controller;
    final route = controller.route;
    if (route != _route) {
      _route = route;
      _previous = _current = null;
      _traveled = const [];
      _line = route == null ? const [] : [_feature(route.geometry)];
      _destination = [
        if (route?.geometry.lastOrNull case final end?)
          Feature(geometry: Point(end.toGeographic())),
      ];
    }
    final state = controller.state;
    if (state == _current) return;
    _previous = _current;
    _current = state;
    // The user is still gliding from the previous location to the current one.
    final previous = _previous;
    if (route != null &&
        previous is TripNavigating &&
        previous.deviation is NoDeviation) {
      _traveled = [_feature(_traveledLine(route, previous))];
    }
  }

  static List<GeographicCoordinate> _traveledLine(
    NavigationRoute route,
    TripNavigating state,
  ) {
    final done = route.steps.length - state.remainingSteps.length;
    return [
      for (final step in route.steps.take(done)) ...step.geometry,
      if (state.currentStepGeometryIndex case final index?)
        ...?state.currentStep?.geometry.take(index + 1),
      state.snappedUserLocation.coordinate,
    ];
  }

  void _moveCamera() {
    final map = MapController.maybeOf(context);
    final location = widget.controller.location;
    final route = _route;
    _isTracking = false;
    if (map == null) return;
    final move = ++_moves;
    switch (widget.camera) {
      case .following when location != null:
        unawaited(
          map
              .animateCamera(
                .position(
                  center: location.coordinate.toGeographic(),
                  zoom: widget.zoom,
                  bearing: location.course,
                  pitch: widget.pitch,
                  focus: widget.alignment,
                ),
              )
              .then((_) {
                if (!mounted || move != _moves || widget.camera != .following) {
                  return;
                }
                setState(() => _isTracking = true);
              }),
        );
      case .overview when route != null:
        unawaited(
          map.animateCamera(
            .bounds(
              GeoBox(
                west: route.bounds.southWest.lng,
                south: route.bounds.southWest.lat,
                east: route.bounds.northEast.lng,
                north: route.bounds.northEast.lat,
              ),
              margin: const .all(40),
              focus: .center,
              bearing: 0,
              pitch: 0,
            ),
          ),
        );
      case _:
        break;
    }
  }

  void _onCameraMoveStart(MapEventCameraMoveStart event) {
    if (event.reason != CameraChangeReason.gesture ||
        widget.camera == NavigationCamera.free) {
      return;
    }
    _moves++;
    setState(() => _isTracking = false);
    widget.onCameraChanged?.call(.free);
  }

  Future<void> _loadArrow() async {
    final color = _arrowColor = widget.style.routeColor;
    final arrow = await _drawArrow(color);
    if (mounted && color == _arrowColor) setState(() => _arrow = arrow);
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    return MapChild(
      onCameraMoveStart: _onCameraMoveStart,
      layers: [
        _RouteLineLayer(
          list: _line,
          color: style.routeBorderColor,
          scale: 1.4,
        ),
        _RouteLineLayer(list: _line, color: style.routeColor),
        _RouteLineLayer(list: _traveled, color: style.traveledColor),
        CircleLayer(
          points: _destination,
          radius: const .literal(8),
          color: const .literal(Color(0xFFFFFFFF)),
          strokeWidth: const .literal(4),
          strokeColor: .literal(style.routeBorderColor),
        ),
      ],
      // Without the arrow, the layer would show a dot first.
      child: _arrow == null
          ? null
          : UserLocationLayer(
              locations: _locations,
              // The usual time between two locations, for a steady movement.
              animationDuration: const Duration(seconds: 1),
              tracking: _isTracking ? .positionAndHeading : .none,
              trackingAlignment: _isTracking ? widget.alignment : null,
              style: UserLocationStyle(
                color: style.routeColor,
                // The arrow shows the heading. Drawing the cone for nothing
                // can also break the arrow: on web with WebAssembly, Flutter
                // 3.47 mixes up the sizes of two PNGs it encodes at once.
                showHeading: false,
                // While the camera turns with the user, the arrow points up. The
                // map would tilt it by up to 12 degrees on a pitched map.
                rotateIcon: !_isTracking,
                icon: .bytes(_arrow!, pixelRatio: _arrowPixelRatio),
              ),
            ),
    );
  }
}

/// The locations of [controller] for the map, starting with the current one.
Stream<maplibre.UserLocation> _locationsOf(NavigationController controller) =>
    Stream.multi((events) {
      UserLocation? last;
      void send() {
        final location = controller.location;
        if (location == null || location == last) return;
        last = location;
        events.add(
          maplibre.UserLocation(
            position: location.coordinate.toGeographic(),
            accuracy: location.horizontalAccuracy,
            heading: location.course,
            timestamp: location.timestamp,
          ),
        );
      }

      controller.addListener(send);
      events.onCancel = () => controller.removeListener(send);
      send();
    });

Feature<LineString> _feature(List<GeographicCoordinate> line) => Feature(
  geometry: LineString.from([for (final point in line) point.toGeographic()]),
);

extension on GeographicCoordinate {
  Geographic toGeographic() => Geographic(lon: lng, lat: lat);
}

/// A line with round corners below the labels of the map, which is wider at
/// higher zoom levels.
class const _RouteLineLayer({
  required super.list,
  required final Color color,

  /// Scales the width.
  final double scale = 1,
}) extends Layer<Feature<LineString>> {
  this : super(anchor: const LayerAnchor.belowLabels());

  @override
  StyleLayer createStyleLayer({required String id, required String sourceId}) =>
      LineStyleLayer(
        id: id,
        sourceId: sourceId,
        cap: const .literal(LineCap.round),
        join: const .literal(LineJoin.round),
        color: .literal(color),
        width: Expression.interpolate(
          const .exponential(1.5),
          Expression.zoom(),
          {
            5: .literal(3 * scale),
            14: .literal(6 * scale),
            18: .literal(18 * scale),
          },
        ),
      );

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is _RouteLineLayer &&
      other.color == color &&
      other.scale == scale;

  @override
  int get hashCode => Object.hash(super.hashCode, color, scale);
}

const _arrowPixelRatio = 3.0;

/// Draws the user as an arrow that points up, as a PNG.
Future<Uint8List> _drawArrow(Color color) async {
  const size = 44.0;
  final recorder = ui.PictureRecorder();
  final arrow = Path()
    ..addPolygon(const [
      Offset(22, 5),
      Offset(37, 38),
      Offset(22, 31),
      Offset(7, 38),
    ], true);
  Canvas(recorder)
    ..scale(_arrowPixelRatio)
    ..drawShadow(arrow, const Color(0xFF000000), 2, false)
    ..drawPath(
      arrow,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round,
    )
    ..drawPath(arrow, Paint()..color = color);
  final picture = recorder.endRecording();
  final pixels = (size * _arrowPixelRatio).round();
  final image = await picture.toImage(pixels, pixels);
  picture.dispose();
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return bytes!.buffer.asUint8List();
}
