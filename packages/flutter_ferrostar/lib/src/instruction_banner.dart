import 'package:ferrostar/ferrostar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_ferrostar/src/lane_guidance.dart';
import 'package:flutter_ferrostar/src/maneuver_icon.dart';
import 'package:flutter_ferrostar/src/navigation_labels.dart';
import 'package:flutter_ferrostar/src/navigation_style.dart';

/// The next maneuver of [state], with its distance and the lanes to take.
class const InstructionBanner({
  /// The state of the trip, or null before the first location.
  required final TripState? state,

  super.key,

  /// Whether a new route is on its way.
  final bool isRerouting = false,

  /// The colors and text styles.
  final NavigationStyle style = const NavigationStyle(),

  /// The texts.
  final NavigationLabels labels = const NavigationLabels(),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: style.bannerColor,
        borderRadius: .circular(16),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8)],
      ),
      child: Padding(
        padding: const .all(16),
        child: switch (state) {
          _ when isRerouting => _message(labels.rerouting),
          null => _message(labels.waitingForLocation),
          TripComplete() => _message(labels.arrived, type: .arrive),
          final TripNavigating state => _instruction(state),
        },
      ),
    ),
  );

  Widget _message(String text, {ManeuverType? type}) => Row(
    spacing: 16,
    children: [
      if (type != null)
        ManeuverIcon(type: type, size: 40, color: style.onBannerColor),
      Expanded(child: Text(text, style: _text(20, .w600))),
    ],
  );

  Widget _instruction(TripNavigating state) {
    final step = state.currentStep;
    final instruction = state.visualInstruction;
    final content = instruction?.primary;
    final drivingSide = step?.drivingSide ?? DrivingSide.right;
    final sub = instruction?.sub;
    final lanes = sub?.lanes ?? content?.lanes ?? const [];
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        Row(
          spacing: 16,
          children: [
            if (content != null)
              ManeuverIcon.of(
                content,
                size: 56,
                drivingSide: drivingSide,
                color: style.onBannerColor,
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    labels.distance(state.progress.distanceToNextManeuver),
                    style: _text(28, .w700),
                  ),
                  Text(
                    content?.text ?? step?.instruction ?? '',
                    maxLines: 2,
                    overflow: .ellipsis,
                    style: _text(18, .w500),
                  ),
                  if (instruction?.secondary case final secondary?)
                    Text(
                      secondary.text,
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: _text(15, .w400),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (lanes.isNotEmpty)
          LaneGuidance(lanes: lanes, color: style.onBannerColor)
        else if (sub != null)
          Row(
            spacing: 8,
            children: [
              ManeuverIcon.of(
                sub,
                size: 24,
                drivingSide: drivingSide,
                color: style.onBannerColor,
              ),
              Expanded(
                child: Text(
                  sub.text,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: _text(15, .w500),
                ),
              ),
            ],
          ),
      ],
    );
  }

  TextStyle _text(double size, FontWeight weight) =>
      style.text(style.onBannerColor, size: size, weight: weight);
}
