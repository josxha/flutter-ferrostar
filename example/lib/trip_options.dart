import 'package:maplibre/maplibre.dart' show MapStyle;
import 'package:maplibre_ferrostar/maplibre_ferrostar.dart';

/// What to ask a routing service for, besides the points.
typedef RouteOptions = ({
  RoutingService service,
  TravelMode mode,
  VoiceLanguage language,
});

/// The public routing services of the app, which need no key.
///
/// They are for light use only, see the notice of `requestRoute`. Run your own
/// server or pay for a service in your app.
enum RoutingService {
  /// https://valhalla.openstreetmap.de
  valhalla('Valhalla', hasVoice: true),

  /// https://routing.openstreetmap.de
  osrm('OSRM', hasVoice: false);

  const new(this.label, {required this.hasVoice});

  final String label;

  /// Whether the service writes instructions to speak, in [VoiceLanguage]s.
  final bool hasVoice;
}

/// How the user travels.
enum TravelMode {
  car('Car', valhalla: 'auto', osrm: 'car'),
  bicycle('Bicycle', valhalla: 'bicycle', osrm: 'bike'),
  walking('Walk', valhalla: 'pedestrian', osrm: 'foot');

  const new(this.label, {required this.valhalla, required this.osrm});

  final String label;

  /// The names of the routing services.
  final String valhalla;
  final String osrm;

  /// When a step is done and when the user is off the route.
  NavigationConfig get config => switch (this) {
    .car => NavigationConfig(),
    .bicycle => NavigationConfig(
      stepAdvance: .distanceEntryAndExit(distanceToEndOfStep: 20),
      deviationTracking: .staticThreshold(maxAcceptableDeviation: 30),
    ),
    .walking => NavigationConfig(
      stepAdvance: .distanceEntryAndSnappedExit(
        distanceToEndOfStep: 10,
        distanceAfterEndOfStep: 3,
      ),
      deviationTracking: .staticThreshold(maxAcceptableDeviation: 25),
    ),
  };
}

/// The languages of the instructions, out of those of Valhalla.
enum VoiceLanguage {
  english('English', 'en-US'),
  german('Deutsch', 'de-DE'),
  spanish('Español', 'es-ES'),
  french('Français', 'fr-FR'),
  italian('Italiano', 'it-IT'),
  dutch('Nederlands', 'nl-NL'),
  polish('Polski', 'pl-PL'),
  portuguese('Português', 'pt-PT');

  const new(this.label, this.tag);

  final String label;
  final String tag;
}

/// The routes to try without choosing points.
enum ExampleRoute {
  salzburg(
    'Salzburg',
    GeographicCoordinate(47.812783, 13.047055),
    GeographicCoordinate(47.794676, 13.049845),
  ),
  berlin(
    'Berlin',
    GeographicCoordinate(52.5163, 13.3777),
    GeographicCoordinate(52.5219, 13.4132),
  ),
  maloja(
    'Maloja Pass',
    GeographicCoordinate(46.39115, 9.6664),
    GeographicCoordinate(46.40305, 9.6956),
  );

  const new(this.label, this.start, this.destination);

  final String label;
  final GeographicCoordinate start;
  final GeographicCoordinate destination;
}

/// The maps of the app, which need no key.
enum MapChoice {
  colorful(
    'VersaTiles Colorful',
    MapStyle.url(
      'https://tiles.versatiles.org/assets/styles/colorful/style.json',
    ),
  ),
  dark(
    'VersaTiles Dark',
    MapStyle.url(
      'https://tiles.versatiles.org/assets/styles/eclipse/style.json',
    ),
    isDark: true,
  ),
  liberty(
    'OpenFreeMap Liberty',
    MapStyle.url('https://tiles.openfreemap.org/styles/liberty'),
  ),
  imagery(
    'Mapterhorn imagery in 3D',
    MapStyle.json(_imagery),
    // Farther away, as the images are only sharp in and around Switzerland.
    zoom: 16,
    pitch: 60,
  );

  const new(
    this.label,
    this.style, {
    this.isDark = false,
    this.zoom = 17,
    this.pitch = 50,
  });

  final String label;
  final MapStyle style;

  /// Whether the panels above the map are dark too.
  final bool isDark;

  /// The camera while it follows the user.
  final double zoom;
  final double pitch;
}

/// The imagery of Mapterhorn on its terrain.
///
/// The map shows nothing for a tile that is missing. So `detail`, which only
/// exists in and around Switzerland, is above `imagery`, and the terrain stops
/// at the last zoom level that exists everywhere.
const _imagery = '''
{
  "version": 8,
  "sources": {
    "imagery": {
      "type": "raster",
      "tiles": ["https://tiles.mapterhorn.com/imagery/{z}/{x}/{y}.webp"],
      "tileSize": 512,
      "maxzoom": 13,
      "attribution": "<a href='https://mapterhorn.com/attribution'>© Mapterhorn</a>"
    },
    "detail": {
      "type": "raster",
      "tiles": ["https://tiles.mapterhorn.com/imagery/{z}/{x}/{y}.webp"],
      "tileSize": 512,
      "minzoom": 14,
      "maxzoom": 19
    },
    "terrain": {
      "type": "raster-dem",
      "tiles": ["https://tiles.mapterhorn.com/{z}/{x}/{y}.webp"],
      "tileSize": 512,
      "maxzoom": 12,
      "encoding": "terrarium"
    }
  },
  "terrain": {"source": "terrain"},
  "sky": {
    "sky-color": "#6fa8dc",
    "horizon-color": "#e6eef5",
    "fog-color": "#e6eef5",
    "sky-horizon-blend": 0.6,
    "horizon-fog-blend": 0.5,
    "fog-ground-blend": 0.8
  },
  "layers": [
    {"id": "imagery", "type": "raster", "source": "imagery"},
    {"id": "detail", "type": "raster", "source": "detail"}
  ]
}
''';

/// One end of the route.
enum TripPoint {
  start('Start'),
  destination('Destination');

  const new(this.label);

  final String label;
}

/// Everything that the user chooses before the navigation.
class const TripSettings({
  /// The example to follow, or null for a route between own points.
  final ExampleRoute? example = .salzburg,
  final GeographicCoordinate? _start,
  final GeographicCoordinate? _destination,

  /// The point that the next tap on the map sets.
  final TripPoint nextPoint = .start,
  final RoutingService service = .valhalla,
  final TravelMode mode = .car,
  final VoiceLanguage language = .english,

  /// Whether the trip is simulated instead of using the GPS.
  final bool isSimulated = true,

  /// How much faster than in reality the simulation is.
  final int speed = 3,

  /// Null until the app knows if it is in dark mode.
  final MapChoice? map,
}) {
  /// The speeds of the simulation. At higher ones, a short step can be over
  /// before the next location.
  static const speeds = [1, 2, 3, 5];

  GeographicCoordinate? get start => example?.start ?? _start;
  GeographicCoordinate? get destination => example?.destination ?? _destination;

  /// The start and the destination, or null until both are chosen.
  List<GeographicCoordinate>? get points => switch ((start, destination)) {
    (final start?, final destination?) => [start, destination],
    _ => null,
  };

  RouteOptions get options =>
      (service: service, mode: mode, language: language);

  /// What the route depends on.
  Object get routeKey => (
    start,
    destination,
    service,
    mode,
    service.hasVoice ? language : null,
  );

  /// Whether the app has the response for this route.
  bool get isBundled =>
      example == .salzburg &&
      service == .valhalla &&
      mode == .car &&
      language == .english;

  /// A route between own points, with [point] at [coordinate].
  TripSettings withPoint(TripPoint point, GeographicCoordinate coordinate) =>
      _copyWith(
        example: null,
        start: point == .start ? coordinate : _start,
        destination: point == .destination ? coordinate : _destination,
        nextPoint: point == .start ? .destination : .start,
      );

  /// The route [example], or one between own points if it is null.
  TripSettings withExample(ExampleRoute? example) =>
      _copyWith(example: example, start: _start, destination: _destination);

  TripSettings copyWith({
    TripPoint? nextPoint,
    RoutingService? service,
    TravelMode? mode,
    VoiceLanguage? language,
    bool? isSimulated,
    int? speed,
    MapChoice? map,
  }) => _copyWith(
    example: example,
    start: _start,
    destination: _destination,
    nextPoint: nextPoint,
    service: service,
    mode: mode,
    language: language,
    isSimulated: isSimulated,
    speed: speed,
    map: map,
  );

  TripSettings _copyWith({
    required ExampleRoute? example,
    required GeographicCoordinate? start,
    required GeographicCoordinate? destination,
    TripPoint? nextPoint,
    RoutingService? service,
    TravelMode? mode,
    VoiceLanguage? language,
    bool? isSimulated,
    int? speed,
    MapChoice? map,
  }) => TripSettings(
    example: example,
    start: start,
    destination: destination,
    nextPoint: nextPoint ?? this.nextPoint,
    service: service ?? this.service,
    mode: mode ?? this.mode,
    language: language ?? this.language,
    isSimulated: isSimulated ?? this.isSimulated,
    speed: speed ?? this.speed,
    map: map ?? this.map,
  );
}
