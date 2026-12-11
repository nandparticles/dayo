# Dayo

Dayo is a local-first, multiplatform manga and anime app targeting compatibility
with Mihon/Tachiyomi extensions and data formats. Its primary goal is a
standalone reader/player with catalog browsing, library, updates, history,
anime, and settings; cross-device sync is optional. Android, iOS, and Linux
(x64) are the initial test-build targets, with Windows deferred.

Compatibility is a work in progress, not a claim of full Mihon parity or
drop-in support. Extension execution, reading/playback integration, and backup
compatibility are gated on verified interfaces and automated tests.

The project specification and milestone requirements are in [agents.md](agents.md).

## Implementation progress

| Area | Status | Notes |
| --- | --- | --- |
| Host runtime foundation | In progress | Java 17 module, JAR loading, extension classloader, Android-compatible shims, and JSON manga RPC dispatch are implemented. |
| Milestone 1: Host Runtime JAR & Manga Smoke Test | Partial; live gate blocked | A strict JSON response validator and focused tests are implemented. The fixture loads and instantiates, but `fetchPopular` reaches `WebView.loadDataWithBaseURL` without an attached platform host, so the live operations and fixture-backed gate remain incomplete. |
| Milestone 2: Anime Extension API & `libmpv` Header Mapping | Groundwork; gate incomplete | Kotlin anime models and Kotlin/native option formatters exist. Host Kotlin tests and the native C mapper test pass, but there is no verified anime API/fixture, anime JSON smoke test, or live `libmpv` integration. |
| Milestone 3: `jlink` Trimming & OpenJDK Zero Verification | Not started | No trimmed image, Zero VM/interpreted-mode assertion, size check, or memory/RSS gate. |
| Milestone 4: Leak-Free C/JNI Embedded Host Wrapper | Not started | No `JNI_CreateJavaVM` wrapper or JNI/ASan/Valgrind stress test. |
| Milestone 5: WebView Challenge/JS Bridge, Playwright Harness & Live `libmpv` Playback Check | Not started | No platform WebView handoff, deterministic challenge harness, or live `MPV_EVENT_FILE_LOADED` check. |
| Milestone 6: Minimal Flutter/Dart Frontend Harness | Client UI and local state started; runtime blocked | Library, Updates, Browse, Anime, History, and Settings sections use local persistence; sync can use the Go API. The extension runtime is not connected, and manga reader/player/WebView integration remains outstanding. |
| Milestone 7: Cross-Platform Test Builds and CI | Flutter builds and packaging workflow in progress; runtime gates pending | CI targets Linux x64, Android debug APK, and an ad-hoc-signed iOS ARM64 IPA for later re-signing. Linux packaging includes tar, AppImage, and RPM artifacts; native runtime/symbol checks remain outstanding. Windows is deferred until a Windows development machine is available. |
| Milestone 8: Standalone Go Backend — History, Progress & Settings Sync API | Partial; race tests pass | SQLite-backed history/library/settings snapshots, revision cursors, and deterministic conflict handling are implemented. Authentication, per-user partitioning, backup compatibility, and client integration are not implemented. |
| Milestone 9: Backup Snapshots & Dart Client End-to-End Sync | Not started | Backup import/export, offline-first Dart sync, and two-device convergence tests are not implemented. |

## What is implemented

### Extension loading

- `host-runtime` is a Gradle Java/Kotlin application module.
- `ExtensionClassLoader` loads extension JARs in a child `URLClassLoader`.
- `ExtensionInspector` loads a named class, constructs it, reads basic source
  metadata, and dispatches manga operations.
- The published Keiyoushi v1.6 Tachiyomi API is extracted from the upstream AAR
  for compilation and runtime use.

### Android compatibility

Starter shims are present for `Application`, `Context`/file-backed
`SharedPreferences`, `Uri`, `Build`, handlers and loops, `SystemClock`,
`Base64`, text/HTML helpers, logging, and WebKit types.

The WebView hook requires a platform host. `WebView.addJavascriptInterface`,
`WebView.removeJavascriptInterface`, `WebView.evaluateJavascript`,
`WebView.loadUrl`, and the JAR-verified `WebView.loadDataWithBaseURL` operation
are forwarded through `WebViewHost` and fail clearly in the headless CLI until
a host is attached. No platform host or working JavaScript-to-host bridge is
implemented yet.

### Manga RPC

`MangaSourceBridge` wraps the v1.6 suspend API operations:

- `getPopularManga`
- `getMangaUpdate`
- `getPageList`

`MangaRpc` serializes manga, chapter, and page results as JSON with
`mangas`/`hasNextPage`, `chapters`, and `pages` payloads.

The supplied
[AllManga JAR](keiyoushi/tachiyomi-en.allanime-v1.6.32.jar) contains the
`keiyoushi.source.Generated` entry class, whose inspected bytecode exposes the
name, language, ID, and base URL. The entry class extends an obfuscated
superclass. The inspector now fetches each smoke-test result once, validates
the exact JSON fields and types (including nullable model fields), and writes
the JSON result to stdout. Focused tests cover valid output, unexpected
fields, and invalid field types. A live end-to-end run of popular, detail,
chapter, and page operations with the target JAR has not passed the Milestone
1 gate: the live run reaches a verified `WebView.loadDataWithBaseURL` call;
without an attached platform host it reports `IllegalStateException`, and the
CLI process did not exit within the 90-second smoke-test limit.

### Network groundwork

The host contains OkHttp-backed network helpers, Java `CookieManager`/cookie-jar
support, user-agent and Cloudflare interceptors, and a starter `HttpSource`
implementation. This is not yet a complete production network/bootstrap shim.

The published API AAR is a compile-time API surface and its `HttpSource`
constructor contains a published stub. A complete host implementation must be
verified against the target extension bytecode before a real extension can run
without compatibility failures.

### Anime and MPV option mapping

Kotlin models describe tracks, episodes, videos, headers, and MPV arguments.
Both Kotlin and native C formatters:

- reject CR/LF in header values; the Kotlin mapper also rejects null bytes
  (the native API accepts NUL-terminated C strings);
- require HTTP token characters in header names;
- escape backslashes and single quotes in track URLs, including when input and
  output use the same buffer;
- reject escaped track output that cannot fit the caller's buffer or the
  function's `int` return value.

The native component is in [native/](native/) and
[third_party/mpv/client.h](third_party/mpv/client.h) provides the local libmpv
C API reference. It does not yet link to or initialize libmpv. The client
header documents API calls, not command-line option semantics; option mapping
is therefore groundwork rather than a verified playback integration.

### Go sync backend

The initial backend in [server/](server/) stores JSON snapshots in SQLite for
the `history`, `library`, and `settings` entity kinds. The `data` payload stays
opaque so clients can serialize the inspected Mihon domain models without the
server imposing an unverified wire schema. History fixtures follow
Mihon's `History` fields (`id`, `chapterId`, `readAt`, and `readDuration`)
from [History.kt](<reference data/mihon/domain/src/main/java/tachiyomi/domain/history/model/History.kt>).

- `POST /v1/sync/push` accepts an atomic batch (maximum 500 snapshots).
- `GET /v1/sync/pull?cursor=<revision>&limit=<count>` returns snapshots after
  the revision cursor (maximum 500 per response) and a `hasMore` flag.
- Conflicts prefer the newer `updatedAt`; equal timestamps are resolved by
  lexicographically greater `deviceId`, then a deletion, then canonical JSON
  payload.
- Pull revisions are server-generated and monotonic. A client's `cursor`
  should advance to the response cursor and continue while `hasMore` is true.

The server has no authentication or per-user data partitioning yet and binds
to `127.0.0.1:8080` by default. It is not ready to expose to an untrusted
network. Start it with `cd server && go run ./cmd/dayo-server`; use
`DAYO_DATABASE_PATH` and `DAYO_LISTEN_ADDR` to override defaults. Run
`cd server && go test -race ./...` to validate the backend.

### Flutter multiplatform client

The app in [app/](app/) is a local-first Flutter client with Library, Updates,
Browse, Anime, History, and Settings sections. Library entries, activity
history, preferences, and pending sync changes are persisted on-device.
Settings can synchronize history, library, and preferences through the
standalone Go server's `/v1/sync/push` and `/v1/sync/pull` endpoints; core
screens do not require a server connection.

Browse exposes an extension RPC console with catalog, manga, and anime
operations. Its `ExtensionRuntime` is injectable for tests, but the default
native bridge is unavailable and clearly reports that requests cannot run.
This scaffold does not yet load Mihon-compatible extensions from the Flutter
app. The dedicated Anime section currently manages local entries and activity;
extension-backed discovery, a manga reader, native playback, FFI/JNI, and the
platform WebView challenge flow remain incomplete.

Widget tests verify navigation, local workspace behavior, sync interactions,
and extension-console behavior without pretending that unavailable native
operations succeeded.

The reusable section-heading widget is adapted from the local Tsumiru browse
UI ([source](<reference data/Tsumiru/lib/src/features/browse_center/presentation/browse/browse_section_grid.dart>)).
Its original copyright notice is retained, and the MPL-2.0 license text is
included in [app/LICENSE-MPL-2.0](app/LICENSE-MPL-2.0). Tsumiru-specific
GraphQL, routing, state-management, and app-theme dependencies were not copied.

Run the app checks and start its Linux desktop runner from `app/`:

```sh
flutter pub get
flutter analyze
flutter test
flutter build linux --debug
flutter run -d linux
```

Flutter runner projects for Android, iOS, and Linux are generated. The Linux
debug bundle has built and remained running in a headless-display smoke test.
Android and iOS builds have not yet been verified; they require their respective
SDK/JDK and macOS/Xcode toolchains.

### Platform build priorities and CI references

The initial test-build targets are **iOS (ARM64), Android, and Linux (x64)**.
Windows (x64) is deferred until a Windows development machine is available.
The [Flutter app workflow](.github/workflows/flutter-app.yml) runs analysis and
widget tests before building Linux x64 tar, AppImage, and RPM packages, an
Android debug APK, and an ad-hoc-signed iOS ARM64 IPA. The IPA includes a
valid ad-hoc code signature and entitlements for later re-signing; it does not
use an Apple Developer certificate or provisioning profile. Workflow artifacts
are retained for seven days. The initial workflow run passed its checks and
builds on [GitHub Actions](https://github.com/nandparticles/dayo/actions/runs/48395147598),
before the Linux AppImage and RPM packaging was added.

Build-script references inspected for planning:

- [Suwayomi-Tsumiru PR checks](https://github.com/Suwayomi/Suwayomi-Tsumiru/blob/main/.github/workflows/pr-checks.yml)
  show Flutter analysis/tests and an Android debug build on Linux runners.
- [Suwayomi-Tsumiru release workflow](https://github.com/Suwayomi/Suwayomi-Tsumiru/blob/main/.github/workflows/release-fork.yml)
  documents a multi-platform Flutter release matrix, including unsigned iOS
  builds. Adapt only relevant steps to Dayo's runtime and native dependencies.
- [Tachidesk-Sorayomi publish workflow](https://github.com/Suwayomi/Tachidesk-Sorayomi/blob/main/.github/workflows/publish.yml)
  is an archived workflow and should be treated as a historical reference.
- [Mangayomi](https://github.com/DattatreyaReddy/mangayomi) has platform project
  directories for Android, iOS, Linux, and Windows; its current repository root
  did not expose a `.github/workflows/` directory during this review.

The local [Tsumiru reference snapshot](<reference data/Tsumiru/>) is partial and
does not include its upstream workflow files; the Dayo workflow is adapted to
the current app layout rather than copied from a donor repository.

## Validation

Previously verified in a development environment:

- Host runtime: `:host-runtime:build` passed, including tests, using Gradle
  9.9.3 and JDK 17.
- Native C mapper: 1/1 CTest passed. The in-place escaping regression test also
  passes with GCC strict warnings and AddressSanitizer/UndefinedBehaviorSanitizer.
- Go sync backend: `go test -race ./...` passed from `server/`.
- Android SDK components and the user-scoped Chrome launcher are installed and
  their versions were verified.

The host-runtime, native, and Go checks above are existing project verification
records; they were not rerun as part of the Flutter app work.

Not verified:

- Platform-specific extension-runtime integration; successful Flutter app
  builds do not verify the JNI/FFI bridge or real extension execution.
- The complete Milestone 1 live smoke test. Serializer/schema unit tests pass,
  but the target fixture run still stops at the missing platform WebView host
  and does not exit promptly.
- The anime/API integration gates and Milestones 3–9.

There is no Gradle wrapper in the repository. Run the Java/Kotlin suite with an
installed Gradle and a JDK 17 toolchain:

```sh
gradle :host-runtime:test
gradle :host-runtime:build
```

Load and inspect an extension JAR:

```sh
gradle :host-runtime:run --args="../keiyoushi/tachiyomi-en.allanime-v1.6.32.jar keiyoushi.source.Generated"
```

Build and run the native mapper test with CMake:

```sh
cmake -S native -B /tmp/dayo-native-check -DCMAKE_BUILD_TYPE=Release
cmake --build /tmp/dayo-native-check
ctest --test-dir /tmp/dayo-native-check --output-on-failure
```

Run the sync backend race tests from its module:

```sh
cd server
go test -race ./...
```

## Next milestone work

1. Attach a real platform WebView host for the verified
   `loadDataWithBaseURL` call and ensure the headless smoke process exits
   cleanly; do not substitute a fake success path.
2. Complete and run the fixture-backed `fetchPopular`, `getEntryDetails`,
   `getChapterList`, and `getPageList` smoke test with strict JSON-schema
   validation.
3. Before completing Milestone 2, obtain an anime fixture and verify its API
   signatures; then complete the anime payload and option-mapping tests.
4. Implement a real FFI/JNI adapter for the extension console so requests
   execute in the host runtime.
5. Extend the existing Linux, Android, and iOS CI jobs with verified native
   runtime and compatibility checks as those components land. Keep Windows
   deferred until a Windows development machine is available.
6. Continue through Milestones 3–9 in [`agents.md`](agents.md). Do not mark a
   milestone complete until its listed automated gate passes.
