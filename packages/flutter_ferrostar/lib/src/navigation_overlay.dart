import 'package:ferrostar/ferrostar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_ferrostar/src/instruction_banner.dart';
import 'package:flutter_ferrostar/src/navigation_button.dart';
import 'package:flutter_ferrostar/src/navigation_controller.dart';
import 'package:flutter_ferrostar/src/navigation_labels.dart';
import 'package:flutter_ferrostar/src/navigation_style.dart';
import 'package:flutter_ferrostar/src/trip_progress_bar.dart';

/// Everything above the map of a navigation: the next maneuver, the progress
/// of the trip, the road, and buttons for the voice and the camera.
///
/// Put it above any map in a [Stack], with the size of the map. Gestures
/// between its parts go to the map.
class const NavigationOverlay({
  /// The trip to show.
  required final NavigationController controller,

  super.key,

  /// Whether the camera of the map follows the user.
  final bool isFollowing = true,

  /// Called with true when the user wants the map to follow, and with false to
  /// see the whole route. Without it, there is no button for that.
  final ValueChanged<bool>? onFollowingChanged,

  /// Called when the user ends the navigation. Without it, there is no button
  /// for that.
  final VoidCallback? onEnd,

  /// The colors and text styles.
  final NavigationStyle style = const NavigationStyle(),

  /// The texts.
  final NavigationLabels labels = const NavigationLabels(),
}) extends StatelessWidget {
  /// From this width on, the panels are beside the map.
  static const double _wide = 700;
  static const double _panelWidth = 380;
  static const double _margin = 12;

  /// How much of a map of [size] the overlay covers at each side, to keep the
  /// user and the route in the rest. [safeArea] is the [MediaQueryData.padding]
  /// around the map.
  static EdgeInsets coveredBy(Size size, {EdgeInsets safeArea = .zero}) =>
      safeArea +
      (size.width >= _wide
          ? const .only(left: _panelWidth + 2 * _margin)
          : const .only(top: 165, bottom: 80));

  @override
  Widget build(BuildContext context) => SafeArea(
    minimum: const .all(_margin),
    child: LayoutBuilder(
      builder: (context, constraints) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) =>
            _build(isWide: constraints.maxWidth + 2 * _margin >= _wide),
      ),
    ),
  );

  Widget _build({required bool isWide}) {
    final state = controller.state;
    final banner = InstructionBanner(
      state: state,
      isRerouting: controller.isRerouting,
      style: style,
      labels: labels,
    );
    final progress = TripProgressBar(
      state: state,
      onEnd: onEnd,
      style: style,
      labels: labels,
    );
    final buttons = _buildButtons();
    final roadName = _buildRoadName();

    if (isWide) {
      return Row(
        crossAxisAlignment: .start,
        children: [
          SizedBox(
            width: _panelWidth,
            child: Column(
              mainAxisAlignment: .spaceBetween,
              children: [banner, progress],
            ),
          ),
          Expanded(
            child: Align(alignment: .bottomCenter, child: roadName),
          ),
          buttons,
        ],
      );
    }
    return Column(
      crossAxisAlignment: .end,
      spacing: 12,
      children: [
        banner,
        buttons,
        const Spacer(),
        if (roadName != null)
          Padding(
            // A map shows its attribution in this corner.
            padding: const .symmetric(horizontal: 36),
            child: Center(child: roadName),
          ),
        progress,
      ],
    );
  }

  Widget _buildButtons() {
    final isMuted = controller.isMuted;
    final onFollowingChanged = this.onFollowingChanged;
    return Column(
      mainAxisSize: .min,
      spacing: 12,
      children: [
        if (controller.onSpokenInstruction != null)
          _button(
            icon: isMuted ? .muted : .sound,
            label: isMuted ? labels.unmute : labels.mute,
            onPressed: () => controller.isMuted = !isMuted,
          ),
        if (onFollowingChanged != null)
          _button(
            icon: isFollowing ? .overview : .follow,
            label: isFollowing ? labels.overview : labels.recenter,
            onPressed: () => onFollowingChanged(!isFollowing),
          ),
      ],
    );
  }

  Widget _button({
    required NavigationIcon icon,
    required String label,
    required VoidCallback onPressed,
  }) => NavigationButton(
    icon: icon,
    label: label,
    onPressed: onPressed,
    backgroundColor: style.surfaceColor,
    color: style.onSurfaceColor,
  );

  /// The road that the user is on, while the map follows.
  Widget? _buildRoadName() {
    final state = controller.state;
    if (!isFollowing ||
        state is! TripNavigating ||
        state.deviation is! NoDeviation) {
      return null;
    }
    final name = state.currentStep?.roadName ?? '';
    if (name.isEmpty) return null;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.routeColor,
        borderRadius: .circular(16),
      ),
      child: Padding(
        padding: const .symmetric(horizontal: 12, vertical: 4),
        child: Text(
          name,
          maxLines: 1,
          overflow: .ellipsis,
          style: style.text(const Color(0xFFFFFFFF), size: 14, weight: .w600),
        ),
      ),
    );
  }
}
