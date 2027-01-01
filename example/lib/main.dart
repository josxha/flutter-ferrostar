import 'package:ferrostar_example/planning_page.dart';
import 'package:maplibre/maplibre.dart' show MapStyle;
import 'package:material_ui/material_ui.dart';

void main() => runApp(const ExampleApp());

/// The example app.
class const ExampleApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Ferrostar for Flutter',
    debugShowCheckedModeBanner: false,
    theme: _theme(.light),
    darkTheme: _theme(.dark),
    home: const PlanningPage(),
  );

  ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: .fromSeed(
      seedColor: const Color(0xFF0B5D3B),
      brightness: brightness,
    ),
  );
}

/// The style of the maps, which needs no API key.
MapStyle mapStyleOf(BuildContext context) => .url(
  Theme.of(context).brightness == .dark
      ? 'https://tiles.versatiles.org/assets/styles/eclipse/style.json'
      : 'https://tiles.versatiles.org/assets/styles/colorful/style.json',
);
