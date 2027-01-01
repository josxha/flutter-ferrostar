import 'dart:async';

import 'package:ferrostar_example/routing.dart';
import 'package:ferrostar_example/trip_options.dart';
import 'package:ferrostar_example/voice.dart';
import 'package:maplibre_ferrostar/maplibre_ferrostar.dart';
import 'package:material_ui/material_ui.dart';

/// Navigates along a route.
class const NavigationPage({
  required final NavigationRoute route,
  required final Stream<UserLocation> locations,
  required final RouteOptions options,
  required final MapChoice map,
  super.key,
}) extends StatefulWidget {
  @override
  State<NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends State<NavigationPage> {
  late final _voice = Voice(widget.options.language.tag);
  late final NavigationController _controller = NavigationController(
    config: widget.options.mode.config,
    requestRoute: (from, waypoints) => requestRoute(
      [from.coordinate, for (final waypoint in waypoints) waypoint.coordinate],
      widget.options,
      course: from.course,
    ),
    onSpokenInstruction: (instruction) =>
        unawaited(_voice.speak(instruction.text)),
    onError: (error, _) => _showError(error),
  );

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTrip);
    unawaited(_start());
  }

  @override
  void dispose() {
    _controller.dispose();
    unawaited(_voice.stop());
    super.dispose();
  }

  Future<void> _start() async {
    try {
      await _controller.start(
        route: widget.route,
        locations: widget.locations,
      );
    } on Object catch (error) {
      _showError(error);
    }
  }

  void _onTrip() {
    if (_controller.isMuted) unawaited(_voice.stop());
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$error')));
  }

  @override
  Widget build(BuildContext context) {
    final map = widget.map;
    return Scaffold(
      body: NavigationView(
        controller: _controller,
        mapStyle: map.style,
        zoom: map.zoom,
        pitch: map.pitch,
        style: map.isDark ? NavigationStyle.dark : const NavigationStyle(),
        onEnd: () => Navigator.of(context).pop(),
      ),
    );
  }
}
