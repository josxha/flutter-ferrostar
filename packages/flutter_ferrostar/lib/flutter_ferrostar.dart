/// Turn-by-turn navigation widgets for Flutter with the Ferrostar engine, for
/// any map.
///
/// Create a `NavigationController`, start it with a route and the locations of
/// the user, and put a `NavigationOverlay` above your map.
library;

export 'package:ferrostar/ferrostar.dart';

export 'src/instruction_banner.dart';
export 'src/lane_guidance.dart';
export 'src/maneuver_icon.dart' show ManeuverIcon;
export 'src/navigation_button.dart' show NavigationButton, NavigationIcon;
export 'src/navigation_controller.dart';
export 'src/navigation_labels.dart';
export 'src/navigation_overlay.dart';
export 'src/navigation_style.dart';
export 'src/speed_limit_sign.dart';
export 'src/step_list.dart';
export 'src/trip_progress_bar.dart';
