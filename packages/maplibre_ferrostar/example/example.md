# Example

The [example app](https://github.com/josxha/flutter-ferrostar/tree/main/example)
of the repository uses this package. Try it
[in your browser](https://josxha.github.io/flutter-ferrostar/).

```dart
final controller = NavigationController();
await controller.start(
  route: route,
  // Or the locations of the device.
  locations: simulateDrive(route),
);

// In a build method:
NavigationView(
  controller: controller,
  mapStyle: const .url(
    'https://tiles.versatiles.org/assets/styles/colorful/style.json',
  ),
  onEnd: () => Navigator.of(context).pop(),
)
```
