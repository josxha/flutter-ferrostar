import 'package:flutter/foundation.dart';

/// The units of the distances that the widgets show.
enum DistanceUnits {
  /// Kilometers and meters.
  metric,

  /// Miles and feet.
  imperial,
}

/// The texts of the widgets in English.
///
/// Extend it to translate them or to format numbers differently. The
/// instructions come from the routing service, which usually takes a language.
@immutable
class const NavigationLabels({
  /// The units of [distance].
  final DistanceUnits units = .metric,
}) {
  /// Shown in place of the instruction after the arrival.
  String get arrived => 'You have arrived';

  /// Shown while a new route is on its way.
  String get rerouting => 'Finding a new route';

  /// Shown before the first location.
  String get waitingForLocation => 'Waiting for your location';

  /// The button that ends the navigation.
  String get end => 'End navigation';

  /// The button that turns the voice off.
  String get mute => 'Mute the voice';

  /// The button that turns the voice on.
  String get unmute => 'Unmute the voice';

  /// The button that shows the whole route.
  String get overview => 'Show the whole route';

  /// The button that follows the user again.
  String get recenter => 'Follow my location';

  /// A distance of [meters].
  String distance(double meters) {
    final (small, perSmall, large, perLarge) = switch (units) {
      DistanceUnits.metric => ('m', 1.0, 'km', 1000.0),
      DistanceUnits.imperial => ('ft', 0.3048, 'mi', 1609.344),
    };
    // Small units up to 950 m or 950 ft.
    final count = meters / perSmall;
    final step = count < 300 ? 10 : 50;
    final rounded = (count / step).round() * step;
    if (rounded < 1000) return '$rounded $small';
    final largeCount = meters / perLarge;
    return '${largeCount.toStringAsFixed(largeCount < 9.95 ? 1 : 0)} $large';
  }

  /// A time span, such as the rest of the trip.
  String duration(Duration duration) {
    final minutes = (duration.inSeconds / 60).ceil();
    return minutes < 60
        ? '$minutes min'
        : '${minutes ~/ 60} h ${minutes % 60} min';
  }

  /// A time of day, such as the one of the arrival.
  String time(DateTime time, {required bool use24HourFormat}) {
    final minute = time.minute.toString().padLeft(2, '0');
    if (use24HourFormat) return '${time.hour}:$minute';
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    return '$hour:$minute ${time.hour < 12 ? 'AM' : 'PM'}';
  }
}
