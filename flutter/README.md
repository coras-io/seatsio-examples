# Coras + seats.io, Flutter example

Flutter screen that renders a seat map for one Coras performance. See `../README.md` for the data
flow and config.

## Run

The `seatsio` package wraps a native WebView, so it runs on Android, iOS or macOS, not web. For a
browser version use the Vue example.

```bash
cd examples/flutter
flutter create .     # adds the android/ ios/ platform folders
flutter pub get
flutter run \
  --dart-define=CORAS_API_BASE=https://your-coras-api \
  --dart-define=CORAS_DISTRIBUTOR_ID=your-distributor-id
```

Needs an emulator or device. Selecting a seat prints to the debug console.

## Files

- `lib/coras.dart` - config, API calls, and the transform. This is the reusable part.
- `lib/main.dart` - fetch on load, build the config, render the chart.

## Notes

- Widget is `SeatsioWebView`, config is the builder-style `SeatingChartConfig`. Names match the
  `seatsio` version pinned in `pubspec.yaml`, so check the changelog if you bump it.
- The package has no `selectableObjects`, so availability uses `objectWithoutCategorySelectable = false`.
- To show another date, change `date` + `instanceId` in `lib/coras.dart`.
