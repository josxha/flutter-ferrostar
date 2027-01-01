# Example app

Plans a route on a map and navigates along it, with a simulated drive or with
the location of the device. CI publishes it to
<https://josxha.github.io/flutter-ferrostar/>.

```bash
../tool/build_web.sh   # once, Flutter needs its files on every platform
flutter run
```

- `lib/routing.dart`: requests routes from the public Valhalla server of
  FOSSGIS. It is for demos and light use only, so host your own or use another
  service in your app.
- `lib/device_locations.dart`: the locations of `geolocator`.
- `lib/navigation_page.dart`: the navigation with rerouting and a voice.

`assets/salzburg.json` is a response of that server, made from
[OpenStreetMap](https://www.openstreetmap.org/copyright) data (ODbL).
