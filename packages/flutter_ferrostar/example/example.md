# Example

The [example app](https://github.com/josxha/flutter-ferrostar/tree/main/example)
of the repository uses this package. Try it
[in your browser](https://josxha.github.io/flutter-ferrostar/).

```dart
final controller = NavigationController(
  requestRoute: (from, waypoints) => myRoutingService(from, waypoints),
  onSpokenInstruction: (instruction) => myVoice.speak(instruction.text),
);
await controller.start(route: route, locations: locations);

// In a build method, with any map:
Stack(
  children: [
    MyMap(),
    Positioned.fill(child: NavigationOverlay(controller: controller)),
  ],
)
```
