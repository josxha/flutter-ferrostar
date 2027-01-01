import 'dart:async';

import 'package:ferrostar_example/routing.dart';
import 'package:ferrostar_example/trip_options.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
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
  final _tts = FlutterTts();
  late final NavigationController _controller = NavigationController(
    config: widget.options.mode.config,
    requestRoute: (from, waypoints) => requestRoute(
      [from.coordinate, for (final waypoint in waypoints) waypoint.coordinate],
      widget.options,
      course: from.course,
    ),
    onSpokenInstruction: (instruction) => unawaited(_speak(instruction.text)),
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
    unawaited(_stopSpeaking());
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
    if (_controller.isMuted) unawaited(_stopSpeaking());
  }

  // flutter_tts has no Linux version.
  Future<void> _speak(String text) async {
    try {
      await _tts.setLanguage(widget.options.language.tag);
      await _tts.speak(text);
    } on MissingPluginException catch (_) {}
  }

  Future<void> _stopSpeaking() async {
    try {
      await _tts.stop();
    } on MissingPluginException catch (_) {}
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
