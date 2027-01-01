import 'dart:async';

import 'package:ferrostar_example/device_locations.dart';
import 'package:ferrostar_example/main.dart';
import 'package:ferrostar_example/navigation_page.dart';
import 'package:ferrostar_example/routing.dart';
import 'package:maplibre/maplibre.dart' hide UserLocation;
import 'package:maplibre_ferrostar/maplibre_ferrostar.dart';
import 'package:material_ui/material_ui.dart';

/// Picks the start and the destination on a map.
class const PlanningPage({super.key}) extends StatefulWidget {
  @override
  State<PlanningPage> createState() => _PlanningPageState();
}

class _PlanningPageState extends State<PlanningPage> {
  static const _labels = NavigationLabels();

  MapController? _map;
  TravelMode _mode = .car;

  /// The start and the destination, or only the start while the user picks.
  List<GeographicCoordinate> _points = const [];
  NavigationRoute? _route;
  bool _isLoading = true;

  /// Counts the requests, so that only the latest one shows its route.
  int _requests = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadDemo());
  }

  Future<void> _loadDemo() => _load(() async {
    await Ferrostar.ensureInitialized();
    return loadDemoRoute();
  });

  Future<void> _requestRoute() =>
      _load(() => requestRoute(_points, mode: _mode));

  Future<void> _load(Future<NavigationRoute?> Function() load) async {
    final request = ++_requests;
    setState(() => _isLoading = true);
    NavigationRoute? route;
    String? error;
    try {
      route = await load();
      if (route == null) error = 'There is no route between these points.';
    } on Object catch (e) {
      error = 'The route could not be loaded: $e';
    }
    if (!mounted || request != _requests) return;
    setState(() {
      _isLoading = false;
      _route = route;
      if (route != null) {
        _points = [route.geometry.first, route.geometry.last];
      }
    });
    if (error != null) _showMessage(error);
    await _showRoute();
  }

  Future<void> _showRoute() async {
    final route = _route;
    if (route == null) return;
    await _map?.animateCamera(
      .points([
        for (final point in route.geometry) point.toGeographic(),
      ], margin: const .all(48)),
    );
  }

  void _onTap(Geographic position) {
    final point = GeographicCoordinate(position.lat, position.lon);
    if (_points.length == 1) {
      _points = [..._points, point];
      unawaited(_requestRoute());
      return;
    }
    setState(() {
      _requests++;
      _isLoading = false;
      _route = null;
      _points = [point];
    });
  }

  Future<void> _startAtDevice() async {
    try {
      final location = await requestDeviceLocation();
      if (!mounted) return;
      if (location == null) return _showMessage('The location is not allowed.');
      setState(() {
        _requests++;
        _isLoading = false;
        _route = null;
        _points = [location];
      });
      await _map?.animateCamera(
        .position(center: location.toGeographic(), zoom: 14),
      );
    } on Object catch (error) {
      _showMessage('Your location is not available: $error');
    }
  }

  Future<void> _navigate() async {
    try {
      final locations = await requestDeviceLocations();
      if (locations == null) {
        return _showMessage('The location is not allowed.');
      }
      _open(locations);
    } on Object catch (error) {
      _showMessage('Your location is not available: $error');
    }
  }

  void _open(Stream<UserLocation> locations) {
    final route = _route;
    if (!mounted || route == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            NavigationPage(route: route, locations: locations, mode: _mode),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        Expanded(child: _buildMap(context)),
        _buildPanel(context),
      ],
    ),
  );

  Widget _buildMap(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return MapLibreMap(
      options: MapOptions(
        style: mapStyleOf(context),
        initCamera: const .position(
          center: Geographic(lon: 13.05, lat: 47.804),
          zoom: 12.5,
        ),
      ),
      onMapCreated: (controller) {
        _map = controller;
        unawaited(_showRoute());
      },
      onClick: (event) => _onTap(event.point),
      layers: [
        PolylineLayer(
          polylines: [
            if (_route case final route?)
              Feature(
                geometry: LineString.from([
                  for (final point in route.geometry) point.toGeographic(),
                ]),
              ),
          ],
          color: .literal(colors.primary),
          width: const .literal(6),
          anchor: const .belowLabels(),
        ),
        CircleLayer(
          points: [
            for (final point in _points)
              Feature(geometry: Point(point.toGeographic())),
          ],
          radius: const .literal(8),
          color: .literal(colors.surface),
          strokeWidth: const .literal(4),
          strokeColor: .literal(colors.primary),
        ),
      ],
      children: const [SourceAttribution()],
    );
  }

  Widget _buildPanel(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    final route = _route;
    final duration = route?.steps.fold<double>(0, (s, e) => s + e.duration);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const .all(16),
        child: Column(
          spacing: 12,
          children: [
            Text(
              switch (route) {
                _ when _isLoading => 'Loading the route…',
                final route? =>
                  '${_labels.duration(.new(seconds: duration!.round()))} · '
                      '${_labels.distance(route.distance)}',
                null when _points.length == 1 =>
                  'Tap the map to choose the destination',
                null => 'Tap the map to choose the start',
              },
              style: texts.titleLarge,
            ),
            if (route != null)
              Text(
                'Tap the map to plan another route.',
                style: texts.bodyMedium,
              ),
            SegmentedButton<TravelMode>(
              segments: [
                for (final mode in TravelMode.values)
                  ButtonSegment(value: mode, label: Text(mode.label)),
              ],
              selected: {_mode},
              onSelectionChanged: (selection) {
                setState(() => _mode = selection.single);
                if (_points.length == 2) unawaited(_requestRoute());
              },
            ),
            Wrap(
              alignment: .center,
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: route == null || _isLoading
                      ? null
                      : () => _open(simulateDrive(route, speedFactor: 3)),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Simulate the drive'),
                ),
                OutlinedButton.icon(
                  onPressed: route == null || _isLoading ? null : _navigate,
                  icon: const Icon(Icons.navigation),
                  label: const Text('Navigate'),
                ),
                TextButton.icon(
                  onPressed: _startAtDevice,
                  icon: const Icon(Icons.my_location),
                  label: const Text('Start at my location'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

extension on GeographicCoordinate {
  Geographic toGeographic() => Geographic(lon: lng, lat: lat);
}
