# Where Is My Bus SG

Live bus arrival times for Singapore, from LTA DataMall. Find a stop, see when the next buses come, and keep your favourite stops one tap away. No account, no ads, no tracking.

## Run it

You need Flutter stable (3.41 or later; the app needs Dart `^3.11.1`) and an LTA DataMall API key.

```bash
flutter pub get
flutter run --dart-define=LTA_API_KEY=your_key
```

The key is passed only at build time. Never commit it.

## Get it

- iOS: on the App Store as "Where Is My Bus SG".
- Android: coming after the iOS 2.0 release.

## Development notes

Working notes live in `dev/` (`plan.md`, `spec.md`, `progress.md`). `docs/` is the public website.
