# Dayo app

The Flutter frontend currently provides an extension RPC console. The Linux
debug app has been built and smoke-launched; Android and iOS runner projects
have been generated but their builds are not yet verified. The native extension
runtime is not connected, so requests fail explicitly until the JNI/FFI adapter
is implemented.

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

GitHub Actions builds Linux x64, Android, and unsigned iOS ARM64 artifacts
after running analysis and widget tests. See the [workflow](../.github/workflows/flutter-app.yml).
