import 'dart:convert';

import 'package:ferrostar/src/bindings.dart' as bindings;
import 'package:ferrostar/src/exception.dart';
import 'package:ferrostar/src/json.dart';
import 'package:ferrostar/src/location.dart';

/// A route from the start to the destination.
///
/// Get one from a routing service with [parseOsrm], or create it yourself for
/// a service with another format.
final class const NavigationRoute({
  /// The line of the whole route.
  required final List<GeographicCoordinate> geometry,

  /// The area that the route covers.
  required final BoundingBox bounds,

  /// The length in meters.
  required final double distance,

  /// The stops, with the start first and the destination last.
  required final List<Waypoint> waypoints,

  /// The steps in order. The first one leaves the start.
  required final List<RouteStep> steps,
}) {
  /// Reads the JSON that [toJson] writes.
  factory fromJson(Json json) => NavigationRoute(
    geometry: json.objects('geometry', GeographicCoordinate.fromJson),
    bounds: .fromJson(json.object('bbox')),
    distance: json.number('distance'),
    waypoints: json.objects('waypoints', Waypoint.fromJson),
    steps: json.objects('steps', RouteStep.fromJson),
  );

  /// Reads the routes of an OSRM response, with the best route first.
  ///
  /// OSRM itself, Valhalla (with `"format": "osrm"`), Mapbox and the
  /// `navigate` API of GraphHopper use this format. Ask the service for the
  /// steps, the full geometry, and banner and voice instructions: a route
  /// without them has no instructions to show or speak.
  ///
  /// [polylinePrecision] is the number of decimals in the encoded geometry,
  /// 6 for `polyline6` and 5 for `polyline`.
  ///
  /// Throws a [FerrostarException] if the response has no valid route.
  static List<NavigationRoute> parseOsrm(
    String response, {
    int polylinePrecision = 6,
  }) => [
    for (final route
        in jsonDecode(bindings.parseOsrm(response, polylinePrecision)) as List)
      NavigationRoute.fromJson(route as Json),
  ];

  /// The JSON of the engine, for example to store the route.
  Json toJson() => {
    'geometry': [for (final point in geometry) point.toJson()],
    'bbox': bounds.toJson(),
    'distance': distance,
    'waypoints': [for (final waypoint in waypoints) waypoint.toJson()],
    'steps': [for (final step in steps) step.toJson()],
  };
}

/// How the route passes a [Waypoint].
enum WaypointKind {
  /// The user stops here, such as at the destination.
  stop('Break'),

  /// The route only passes through.
  via('Via');

  const new(this._json);

  final String _json;
}

/// A point that the user wants to visit.
final class const Waypoint({
  /// Where the waypoint is.
  required final GeographicCoordinate coordinate,

  /// Whether the user stops at the waypoint.
  final WaypointKind kind = .stop,

  /// Data of the routing service, as encoded JSON in UTF-8.
  final List<int>? properties,
}) {
  /// Reads the JSON that [toJson] writes.
  factory fromJson(Json json) => Waypoint(
    coordinate: .fromJson(json.object('coordinate')),
    kind: WaypointKind.values.firstWhere((v) => v._json == json['kind']),
    properties: (json['properties'] as List?)?.cast(),
  );

  /// The JSON of the engine.
  Json toJson() => {
    'coordinate': coordinate.toJson(),
    'kind': kind._json,
    'properties': properties,
  };
}

/// Which side of the road traffic drives on.
enum DrivingSide {
  /// Left-hand traffic. Roundabouts go clockwise.
  left,

  /// Right-hand traffic. Roundabouts go counterclockwise.
  right,
}

/// A maneuver, such as a turn, and the way to the next one.
final class const RouteStep({
  /// The line of this step.
  required final List<GeographicCoordinate> geometry,

  /// The length in meters.
  required final double distance,

  /// The estimated time in seconds.
  required final double duration,

  /// The written description of the maneuver.
  required final String instruction,

  /// The name of the road.
  final String? roadName,

  /// The names or numbers of the exits.
  final List<String> exits = const [],

  /// What to show along the step.
  final List<VisualInstruction> visualInstructions = const [],

  /// What to say along the step.
  final List<SpokenInstruction> spokenInstructions = const [],

  /// Encoded JSON objects with data for each segment of [geometry], such as
  /// the speed limit.
  final List<String>? annotations,

  /// The traffic incidents along the step.
  final List<Incident> incidents = const [],

  /// The side that traffic drives on.
  final DrivingSide? drivingSide,

  /// Which exit of a roundabout to take, counted from 1.
  final int? roundaboutExitNumber,
}) {
  /// Reads the JSON that [toJson] writes.
  factory fromJson(Json json) => RouteStep(
    geometry: json.objects('geometry', GeographicCoordinate.fromJson),
    distance: json.number('distance'),
    duration: json.number('duration'),
    instruction: json.string('instruction'),
    roadName: json.stringOrNull('roadName'),
    exits: json.strings('exits'),
    visualInstructions: json.objects(
      'visualInstructions',
      VisualInstruction.fromJson,
    ),
    spokenInstructions: json.objects(
      'spokenInstructions',
      SpokenInstruction.fromJson,
    ),
    annotations: (json['annotations'] as List?)?.cast(),
    incidents: json.objects('incidents', Incident.fromJson),
    drivingSide: switch (json.stringOrNull('drivingSide')) {
      null => null,
      final side => DrivingSide.values.byName(side),
    },
    roundaboutExitNumber: json.integerOrNull('roundaboutExitNumber'),
  );

  /// The JSON of the engine.
  Json toJson() => {
    'geometry': [for (final point in geometry) point.toJson()],
    'distance': distance,
    'duration': duration,
    'instruction': instruction,
    'roadName': roadName,
    'exits': exits,
    'visualInstructions': [for (final v in visualInstructions) v.toJson()],
    'spokenInstructions': [for (final v in spokenInstructions) v.toJson()],
    'annotations': annotations,
    'incidents': [for (final incident in incidents) incident.toJson()],
    'drivingSide': drivingSide?.name,
    'roundaboutExitNumber': roundaboutExitNumber,
  };
}

/// Something to say before a maneuver.
final class const SpokenInstruction({
  /// The text for a text-to-speech engine.
  required final String text,

  /// How far before the maneuver to start speaking, in meters.
  required final double triggerDistanceBeforeManeuver,

  /// A UUID that tells instructions with the same text apart. Use it to speak
  /// each instruction only once.
  required final String utteranceId,

  /// The same as Speech Synthesis Markup Language. Prefer it if your engine
  /// understands it.
  final String? ssml,
}) {
  /// Reads the JSON that [toJson] writes.
  factory fromJson(Json json) => SpokenInstruction(
    text: json.string('text'),
    ssml: json.stringOrNull('ssml'),
    triggerDistanceBeforeManeuver: json.number('triggerDistanceBeforeManeuver'),
    utteranceId: json.string('utteranceId'),
  );

  /// The JSON of the engine.
  Json toJson() => {
    'text': text,
    'ssml': ssml,
    'triggerDistanceBeforeManeuver': triggerDistanceBeforeManeuver,
    'utteranceId': utteranceId,
  };
}

/// Something to show before a maneuver, usually as a banner.
final class const VisualInstruction({
  /// The most important part.
  required final VisualInstructionContent primary,

  /// How far before the maneuver to show it, in meters.
  required final double triggerDistanceBeforeManeuver,

  /// Further details.
  final VisualInstructionContent? secondary,

  /// The maneuver or the lanes that follow right after.
  final VisualInstructionContent? sub,
}) {
  /// Reads the JSON that [toJson] writes.
  factory fromJson(Json json) => VisualInstruction(
    primary: .fromJson(json.object('primaryContent')),
    secondary: switch (json.objectOrNull('secondaryContent')) {
      null => null,
      final content => .fromJson(content),
    },
    sub: switch (json.objectOrNull('subContent')) {
      null => null,
      final content => .fromJson(content),
    },
    triggerDistanceBeforeManeuver: json.number('triggerDistanceBeforeManeuver'),
  );

  /// The JSON of the engine.
  Json toJson() => {
    'primaryContent': primary.toJson(),
    'secondaryContent': secondary?.toJson(),
    'subContent': sub?.toJson(),
    'triggerDistanceBeforeManeuver': triggerDistanceBeforeManeuver,
  };
}

/// One line of a [VisualInstruction].
final class const VisualInstructionContent({
  /// The text to show.
  required final String text,

  /// What kind of maneuver it is, for an icon.
  final ManeuverType? maneuverType,

  /// The direction of the maneuver, for an icon.
  final ManeuverModifier? maneuverModifier,

  /// How many degrees to go around a roundabout. 180 is straight on.
  final int? roundaboutExitDegrees,

  /// The lanes from left to right.
  final List<LaneInfo>? lanes,

  /// The exit numbers, such as `8B`.
  final List<String> exitNumbers = const [],
}) {
  /// Reads the JSON that [toJson] writes.
  factory fromJson(Json json) => VisualInstructionContent(
    text: json.string('text'),
    maneuverType: ManeuverType.values
        .where((v) => v._json == json['maneuverType'])
        .firstOrNull,
    maneuverModifier: ManeuverModifier.values
        .where((v) => v._json == json['maneuverModifier'])
        .firstOrNull,
    roundaboutExitDegrees: json.integerOrNull('roundaboutExitDegrees'),
    lanes: json['laneInfo'] == null
        ? null
        : json.objects('laneInfo', LaneInfo.fromJson),
    exitNumbers: json.strings('exitNumbers'),
  );

  /// The JSON of the engine.
  Json toJson() => {
    'text': text,
    'maneuverType': maneuverType?._json,
    'maneuverModifier': maneuverModifier?._json,
    'roundaboutExitDegrees': roundaboutExitDegrees,
    'laneInfo': lanes?.map((lane) => lane.toJson()).toList(),
    'exitNumbers': exitNumbers,
  };
}

/// A lane before a maneuver.
final class const LaneInfo({
  /// Whether the lane leads along the route.
  required final bool active,

  /// Where the lane leads, such as `straight` and `right`.
  required final List<String> directions,

  /// The one of [directions] that the route takes.
  final String? activeDirection,
}) {
  /// Reads the JSON that [toJson] writes.
  factory fromJson(Json json) => LaneInfo(
    active: json['active']! as bool,
    directions: json.strings('directions'),
    activeDirection: json.stringOrNull('activeDirection'),
  );

  /// The JSON of the engine.
  Json toJson() => {
    'active': active,
    'directions': directions,
    'activeDirection': activeDirection,
  };
}

/// The kind of a maneuver. [ManeuverModifier] has its direction.
enum ManeuverType {
  /// A turn.
  turn('turn'),

  /// The road goes on with another name.
  newName('new name'),

  /// The start of a leg.
  depart('depart'),

  /// The end of a leg.
  arrive('arrive'),

  /// Merge into another road.
  merge('merge'),

  /// Take a ramp onto a highway.
  onRamp('on ramp'),

  /// Take a ramp off a highway.
  offRamp('off ramp'),

  /// Keep to one side where the road splits.
  fork('fork'),

  /// Turn where the road ends.
  endOfRoad('end of road'),

  /// Stay on the road.
  continue_('continue'),

  /// Enter a roundabout.
  roundabout('roundabout'),

  /// Enter a large roundabout with its own name.
  rotary('rotary'),

  /// Turn at a small roundabout that works like a junction.
  roundaboutTurn('roundabout turn'),

  /// Nothing to do, only something to know.
  notification('notification'),

  /// Leave a [roundabout].
  exitRoundabout('exit roundabout'),

  /// Leave a [rotary].
  exitRotary('exit rotary');

  const new(this._json);

  final String _json;
}

/// The direction of a maneuver.
enum ManeuverModifier {
  /// Turn around.
  uTurn('uturn'),

  /// Turn right sharply.
  sharpRight('sharp right'),

  /// Turn right.
  right('right'),

  /// Turn right a little.
  slightRight('slight right'),

  /// Go straight on.
  straight('straight'),

  /// Turn left a little.
  slightLeft('slight left'),

  /// Turn left.
  left('left'),

  /// Turn left sharply.
  sharpLeft('sharp left');

  const new(this._json);

  final String _json;
}

/// Something that disturbs the traffic, such as an accident.
final class const Incident({
  /// Identifies the incident.
  required final String id,

  /// What happened.
  required final IncidentType type,

  /// The index in [RouteStep.geometry] where the incident starts.
  required final int geometryIndexStart,

  /// A short description.
  final String? description,

  /// A longer description.
  final String? longDescription,

  /// When the service created this version of the incident.
  final DateTime? createdAt,

  /// When the incident started or will start.
  final DateTime? startsAt,

  /// When the incident ended or will end.
  final DateTime? endsAt,

  /// How much the incident affects the traffic.
  final IncidentImpact? impact,

  /// The lanes that are blocked.
  final List<BlockedLane> blockedLanes = const [],

  /// The congestion from 0 (none) to 100 (road closed). Another value means
  /// that it is unknown.
  final int? congestion,

  /// Whether the road is closed.
  final bool? closed,

  /// The index in [RouteStep.geometry] where the incident ends.
  final int? geometryIndexEnd,

  /// A more exact type, as free text.
  final String? subType,

  /// The description of [subType].
  final String? subTypeDescription,

  /// The country as ISO 3166-1 alpha-2 code.
  final String? countryCodeAlpha2,

  /// The country as ISO 3166-1 alpha-3 code.
  final String? countryCodeAlpha3,

  /// The names of the roads.
  final List<String> affectedRoadNames = const [],

  /// The area of the incident.
  final BoundingBox? bounds,
}) {
  /// Reads the JSON that [toJson] writes.
  factory fromJson(Json json) => Incident(
    id: json.string('id'),
    type: IncidentType.values.firstWhere(
      (v) => v._json == json['incidentType'],
    ),
    description: json.stringOrNull('description'),
    longDescription: json.stringOrNull('longDescription'),
    createdAt: json.timeOrNull('creationTime'),
    startsAt: json.timeOrNull('startTime'),
    endsAt: json.timeOrNull('endTime'),
    impact: switch (json.stringOrNull('impact')) {
      null => null,
      final impact => IncidentImpact.values.byName(impact),
    },
    blockedLanes: [
      for (final lane in json.strings('lanesBlocked'))
        BlockedLane.values.firstWhere((v) => v._json == lane),
    ],
    congestion: json.objectOrNull('congestion')?.integer('value'),
    closed: json['closed'] as bool?,
    geometryIndexStart: json.integer('geometryIndexStart'),
    geometryIndexEnd: json.integerOrNull('geometryIndexEnd'),
    subType: json.stringOrNull('subType'),
    subTypeDescription: json.stringOrNull('subTypeDescription'),
    countryCodeAlpha2: json.stringOrNull('iso31661Alpha2'),
    countryCodeAlpha3: json.stringOrNull('iso31661Alpha3'),
    affectedRoadNames: json.strings('affectedRoadNames'),
    bounds: switch (json.objectOrNull('bbox')) {
      null => null,
      final bounds => .fromJson(bounds),
    },
  );

  /// The JSON of the engine.
  Json toJson() => {
    'id': id,
    'incidentType': type._json,
    'description': description,
    'longDescription': longDescription,
    'creationTime': createdAt?.toUtc().toIso8601String(),
    'startTime': startsAt?.toUtc().toIso8601String(),
    'endTime': endsAt?.toUtc().toIso8601String(),
    'impact': impact?.name,
    'lanesBlocked': [for (final lane in blockedLanes) lane._json],
    'congestion': switch (congestion) {
      null => null,
      final value => {'value': value},
    },
    'closed': closed,
    'geometryIndexStart': geometryIndexStart,
    'geometryIndexEnd': geometryIndexEnd,
    'subType': subType,
    'subTypeDescription': subTypeDescription,
    'iso31661Alpha2': countryCodeAlpha2,
    'iso31661Alpha3': countryCodeAlpha3,
    'affectedRoadNames': affectedRoadNames,
    'bbox': bounds?.toJson(),
  };
}

/// What kind of [Incident] it is.
enum IncidentType {
  /// An accident.
  accident('accident'),

  /// A traffic jam.
  congestion('congestion'),

  /// Road works.
  construction('construction'),

  /// A broken-down vehicle.
  disabledVehicle('disabled_vehicle'),

  /// Some lanes can't be used.
  laneRestriction('lane_restriction'),

  /// A disturbance of public transport.
  massTransit('mass_transit'),

  /// Anything else.
  miscellaneous('miscellaneous'),

  /// Other news.
  otherNews('other_news'),

  /// An event, such as a concert.
  plannedEvent('planned_event'),

  /// A closed road.
  roadClosure('road_closure'),

  /// Something dangerous on the road.
  roadHazard('road_hazard'),

  /// Bad weather.
  weather('weather');

  const new(this._json);

  final String _json;
}

/// How much an [Incident] affects the traffic.
enum IncidentImpact {
  /// The service doesn't know.
  unknown,

  /// As bad as it gets.
  critical,

  /// A lot.
  major,

  /// A little.
  minor,

  /// Hardly.
  low,
}

/// A lane that an [Incident] blocks.
enum BlockedLane {
  /// The left lane.
  left('left'),

  /// The lane left of the center.
  leftCenter('left center'),

  /// The lane for left turns.
  leftTurnLane('left turn lane'),

  /// The lane in the center.
  center('center'),

  /// The right lane.
  right('right'),

  /// The lane right of the center.
  rightCenter('right center'),

  /// The lane for right turns.
  rightTurnLane('right turn lane'),

  /// The lane for vehicles with several passengers.
  highOccupancy('hov');

  const new(this._json);

  final String _json;
}
