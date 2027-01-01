import 'package:ferrostar/ferrostar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_ferrostar/src/maneuver_icon.dart';
import 'package:flutter_ferrostar/src/navigation_labels.dart';
import 'package:flutter_ferrostar/src/navigation_style.dart';

/// The maneuvers after the next one of [state], with the distance from one to
/// the next. It scrolls if it gets less space than it needs.
class const StepList({
  /// The state of the trip.
  required final TripNavigating state,

  super.key,

  /// The colors and text styles.
  final NavigationStyle style = const NavigationStyle(),

  /// The texts.
  final NavigationLabels labels = const NavigationLabels(),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // A step leads to the maneuver at its end, so the last one has none.
    final steps = state.remainingSteps;
    return ListView.separated(
      shrinkWrap: true,
      primary: false,
      padding: .zero,
      itemCount: lengthOf(state),
      separatorBuilder: (_, _) => Container(
        height: 1,
        color: style.onBannerColor.withValues(alpha: 0.2),
      ),
      itemBuilder: (_, index) => _buildStep(steps[index + 1], steps[index + 2]),
    );
  }

  /// How many maneuvers come after the next one.
  static int lengthOf(TripNavigating state) =>
      state.remainingSteps.length < 2 ? 0 : state.remainingSteps.length - 2;

  Widget _buildStep(RouteStep step, RouteStep next) {
    final content = step.visualInstructions.firstOrNull?.primary;
    return Padding(
      padding: const .symmetric(vertical: 10),
      child: Row(
        spacing: 16,
        children: [
          SizedBox(
            width: 32,
            child: content == null
                ? null
                : ManeuverIcon.of(
                    content,
                    size: 32,
                    drivingSide: step.drivingSide ?? .right,
                    color: style.onBannerColor,
                  ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(labels.distance(step.distance), style: _text(16, .w700)),
                Text(
                  content?.text ?? next.instruction,
                  maxLines: 2,
                  overflow: .ellipsis,
                  style: _text(15, .w400),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  TextStyle _text(double size, FontWeight weight) =>
      style.text(style.onBannerColor, size: size, weight: weight);
}
