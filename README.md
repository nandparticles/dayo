# dayo

An embeddable Suwayomi replacement runtime for Tachiyomi manga extensions,
with groundwork for Aniyomi/Animiru anime extensions and native `libmpv`
playback handoff.

The project specification and milestone requirements are in [agents.md](agents.md).

## Implementation progress

| Area | Status | Notes |
| --- | --- | --- |
| Host runtime foundation | In progress | Java 17 module, JAR loading, extension classloader, Android-compatible shims, and JSON manga RPC dispatch are implemented. |
| Manga Milestone 1 | Partial | Synthetic dispatch tests pass. The supplied AllManga JAR can be loaded and popular/detail/chapter data can be queried; page resolution requires a platform WebView host. |
| Anime Milestone 2 | Groundwork only | Kotlin `Track`, `Episode`, `Video`, and MPV option models plus Kotlin/native header and track escaping exist. No anime JAR or live anime smoke test is present. |
| Milestone 3: Zero/runtime trimming | Not started | There is no `jlink` image, Zero VM verification, memory-flag harness, or RSS gate. |
| Milestone 4: embeddable JNI host | Not started | There is no `JNI_CreateJavaVM` wrapper or JNI leak/sanitizer test. |
| Milestone 5: challenge/`libmpv` integration | Not started | The native mapper does not create or initialize `libmpv`, and no platform WebView challenge bridge exists. |
| Milestone 6: cross-platform packaging | Not started | Linux, Windows, and iOS packaging and symbol/link verification are not implemented. |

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

The WebView hook requires a platform host. `android.webkit.WebView.evaluateJavascript`
and `loadUrl` fail clearly in the headless CLI until `WebViewHost` is attached.

### Manga RPC

`MangaSourceBridge` wraps the v1.6 suspend API operations:

- `getPopularManga`
- `getMangaUpdate`
- `getPageList`

`MangaRpc` serializes manga, chapter, and page results as JSON with
`mangas`/`hasNextPage`, `chapters`, and `pages` payloads.

The supplied
[AllManga JAR](keiyoushi/tachiyomi-en.allanime-v1.6.32.jar) can be loaded as
`keiyoushi.source.Generated`. Existing live CLI runs reached popular,
entry-detail, and chapter data. Page resolution continues into the extension
JavaScript/WebView path and cannot complete in a headless CLI.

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

- reject CR/LF and null bytes in header values;
- reject invalid HTTP header names;
- escape backslashes and single quotes in track URLs.

The native component is in [native/](native/) and `third_party/mpv/client.h`
provides the local libmpv API reference. It does not yet link to or initialize
libmpv.

## Validation

The existing Gradle test reports contain passing synthetic manga dispatch and
anime MPV-mapping tests:

- 1 manga dispatcher test;
- 3 anime mapper tests;
- Android `SharedPreferences`, `Uri`, `Base64`, and WebView tests.

Run the Java/Kotlin suite when Gradle and a JDK are available:

```sh
gradle :host-runtime:test
gradle :host-runtime:build
```

Load and inspect an extension JAR:

```sh
gradle :host-runtime:run --args="keiyoushi/tachiyomi-en.allanime-v1.6.32.jar keiyoushi.source.Generated"
```

Build and run the native mapper test with CMake:

```sh
cmake -S native -B build/native -DCMAKE_BUILD_TYPE=Release
cmake --build build/native
ctest --test-dir build/native --output-on-failure
```

## Current blockers and next work

1. Install or expose a JDK and Gradle in the active shell; this is required to
   rerun the Gradle suite and JAR live smoke test.
2. Inspect the AllManga JAR with `javap` and complete the missing network,
   Android, and WebView bootstrap behavior uncovered by that bytecode.
3. Add a real Aniyomi/Animiru JAR and a verified anime source implementation.
4. Implement native JNI embedding, bounded JVM startup, jlink/Zero packaging,
   platform WebView handoff, and live libmpv initialization.
5. Add strict JSON schemas and automated live smoke gates before considering
   Milestone 1 or 2 complete.
