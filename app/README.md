# Dayo app

Dayo is a local-first Flutter reader frontend with Library, Updates, Browse,
Anime, History, and Settings sections. Library entries, activity history,
appearance preferences, and pending sync changes are persisted on-device.
Settings can sync history, library, and preferences with the standalone Go
server using its `/v1/sync/push` and `/v1/sync/pull` endpoints; the app does not
use Suwayomi APIv2 or GraphQL clients.

Browse exposes the current extension RPC console through the
`ExtensionRuntime` interface. The checked-in host runtime is still a JVM CLI
smoke harness rather than an embedded native Flutter bridge, so the default app
reports the runtime as unavailable and does not pretend extension operations
ran. Anime has its own library and activity UI; episode and stream discovery
will become active when the native extension runtime is wired into the app.

## Run and test

From this directory:

```sh
flutter pub get
flutter test
flutter run -d linux
```

Android requires an installed Android SDK and JDK. iOS requires macOS and
Xcode; an unsigned simulator or device build can be started with
`flutter run -d <ios-device-id>` after Xcode setup.

The Android, iOS, and Linux runner projects are generated from Flutter's
platform templates. Android builds require an installed Android SDK and JDK;
iOS builds require macOS and Xcode. The reusable `SectionHeading` component is
adapted from Tsumiru under MPL-2.0; see [LICENSE-MPL-2.0](LICENSE-MPL-2.0).

GitHub Actions builds Linux x64 tar, AppImage, and RPM artifacts, uploads the
Android APK directly, and uploads the unsigned iOS `.app` bundle as a directory
artifact after analysis and widget tests. See the
[workflow](../.github/workflows/flutter-app.yml).
